import 'package:supabase_flutter/supabase_flutter.dart';

import '../../notifications/data/notification_repository.dart';
import 'conversation_model.dart';

class MessagingRepository {
  MessagingRepository({
    SupabaseClient? supabase,
    NotificationRepository? notificationRepository,
  }) : _supabase = supabase ?? Supabase.instance.client,
       _notificationRepository =
           notificationRepository ?? NotificationRepository();

  final SupabaseClient _supabase;
  final NotificationRepository _notificationRepository;

  String? get currentUserId => _supabase.auth.currentUser?.id;

  Future<String> getOrCreateConversationWith({
    required String otherUserId,
    required String itemId,
    required String itemTitle,
    String? transactionId,
    String transactionType = 'rent',
  }) async {
    final userId = currentUserId;
    if (userId == null) {
      throw Exception('You must be signed in to start a conversation.');
    }
    if (userId == otherUserId) {
      throw Exception('You cannot message yourself.');
    }

    final existing = await _findConversation(userId, otherUserId);
    if (existing != null) return existing;

    final conversation = await _supabase
        .from('conversations')
        .insert({'updated_at': DateTime.now().toIso8601String()})
        .select('id')
        .single();
    final conversationId = conversation['id'].toString();

    await _supabase.from('conversation_participants').insert([
      {'conversation_id': conversationId, 'user_id': userId},
      {'conversation_id': conversationId, 'user_id': otherUserId},
    ]);

    await _notificationRepository.createNotification(
      userId: otherUserId,
      type: 'conversation_started',
      content: 'A conversation was started about $itemTitle.',
      actorId: userId,
      itemId: itemId,
      rentalId: transactionType == 'rent' ? transactionId : null,
    );

    return conversationId;
  }

  Stream<List<ChatMessage>> watchMessages(String conversationId) {
    return _supabase
        .from('messages')
        .stream(primaryKey: ['id'])
        .eq('conversation_id', conversationId)
        .order('created_at')
        .map(
          (rows) => rows
              .map((row) => ChatMessage.fromJson(row))
              .toList(growable: false),
        );
  }

  Future<void> sendMessage({
    required String conversationId,
    required String content,
  }) async {
    final senderId = currentUserId;
    final trimmed = content.trim();
    if (senderId == null) {
      throw Exception('You must be signed in to send messages.');
    }
    if (trimmed.isEmpty) return;

    await _supabase.from('messages').insert({
      'conversation_id': conversationId,
      'sender_id': senderId,
      'content': trimmed,
      'status': 'sent',
    });
    await _supabase
        .from('conversations')
        .update({'updated_at': DateTime.now().toIso8601String()})
        .eq('id', conversationId);

    final otherUserId = await _otherParticipantId(conversationId, senderId);
    if (otherUserId != null) {
      await _notificationRepository.createNotification(
        userId: otherUserId,
        type: 'new_message',
        content: 'New message: $trimmed',
        actorId: senderId,
      );
    }
  }

  Future<void> markConversationRead(String conversationId) async {
    final userId = currentUserId;
    if (userId == null) return;

    await _supabase
        .from('messages')
        .update({'status': 'read'})
        .eq('conversation_id', conversationId)
        .neq('sender_id', userId)
        .neq('status', 'read');
  }

  Future<List<ConversationSummary>> fetchConversations() async {
    final userId = currentUserId;
    if (userId == null) return const [];

    final participantRows = await _supabase
        .from('conversation_participants')
        .select('conversation_id')
        .eq('user_id', userId);
    final conversationIds = (participantRows as List)
        .map((row) => (row as Map)['conversation_id']?.toString())
        .whereType<String>()
        .toList();
    if (conversationIds.isEmpty) return const [];

    final summaries = <ConversationSummary>[];
    for (final conversationId in conversationIds) {
      final otherId = await _otherParticipantId(conversationId, userId);
      if (otherId == null) continue;
      final profile = await _profileFor(otherId);
      final messages = await _supabase
          .from('messages')
          .select()
          .eq('conversation_id', conversationId)
          .order('created_at', ascending: false)
          .limit(1);
      final lastMessage = (messages as List).isEmpty
          ? null
          : Map<String, dynamic>.from(messages.first as Map);
      final unreadRows = await _supabase
          .from('messages')
          .select('id')
          .eq('conversation_id', conversationId)
          .neq('sender_id', userId)
          .neq('status', 'read');

      summaries.add(
        ConversationSummary(
          id: conversationId,
          participantId: otherId,
          participantName: profile['full_name']?.toString() ?? 'Student',
          participantAvatar:
              profile['avatar_url']?.toString() ??
              'https://ui-avatars.com/api/?name=Student',
          lastMessage: lastMessage?['content']?.toString() ?? 'No messages yet',
          lastMessageAt: DateTime.tryParse(
            lastMessage?['created_at']?.toString() ?? '',
          ),
          unreadCount: (unreadRows as List).length,
        ),
      );
    }

    summaries.sort((a, b) {
      final aDate = a.lastMessageAt ?? DateTime.fromMillisecondsSinceEpoch(0);
      final bDate = b.lastMessageAt ?? DateTime.fromMillisecondsSinceEpoch(0);
      return bDate.compareTo(aDate);
    });
    return summaries;
  }

  Stream<List<ConversationSummary>> watchConversations() async* {
    final userId = currentUserId;
    if (userId == null) {
      yield const [];
      return;
    }

    yield await fetchConversations();

    yield* _supabase
        .from('messages')
        .stream(primaryKey: ['id'])
        .order('created_at', ascending: false)
        .asyncMap((_) => fetchConversations());
  }

  Future<String?> _findConversation(String userId, String otherUserId) async {
    final rows = await _supabase
        .from('conversation_participants')
        .select('conversation_id')
        .eq('user_id', userId);
    for (final row in rows as List) {
      final typedRow = row as Map;
      final conversationId = typedRow['conversation_id']?.toString();
      if (conversationId == null) continue;
      final participants = await _supabase
          .from('conversation_participants')
          .select('user_id')
          .eq('conversation_id', conversationId);
      final ids = (participants as List)
          .map((participant) => (participant as Map)['user_id']?.toString())
          .whereType<String>()
          .toSet();
      if (ids.contains(userId) && ids.contains(otherUserId)) {
        return conversationId;
      }
    }
    return null;
  }

  Future<String?> _otherParticipantId(
    String conversationId,
    String userId,
  ) async {
    final participants = await _supabase
        .from('conversation_participants')
        .select('user_id')
        .eq('conversation_id', conversationId);
    for (final row in participants as List) {
      final id = (row as Map)['user_id']?.toString();
      if (id != null && id != userId) return id;
    }
    return null;
  }

  Future<Map<String, dynamic>> _profileFor(String userId) async {
    final response = await _supabase
        .from('profiles')
        .select('full_name, avatar_url')
        .eq('id', userId)
        .maybeSingle();
    return Map<String, dynamic>.from(response ?? const {});
  }
}

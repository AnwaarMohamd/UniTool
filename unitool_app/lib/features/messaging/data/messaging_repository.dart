import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:shared_preferences/shared_preferences.dart';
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
  static final Map<String, List<ConversationSummary>> _memoryCache = {};
  static const String _cachePrefix = 'conversation_summaries_';

  String? get currentUserId => _supabase.auth.currentUser?.id;

  Future<List<ConversationSummary>> getCachedConversations() async {
    final userId = currentUserId;
    if (userId == null) return const [];

    final memory = _memoryCache[userId];
    if (memory != null) return memory;

    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString('$_cachePrefix$userId');
    if (raw == null || raw.isEmpty) return const [];

    final decoded = jsonDecode(raw);
    if (decoded is! List) return const [];

    final cached = decoded
        .whereType<Map>()
        .map(
          (entry) => ConversationSummary.fromCache(
            Map<String, dynamic>.from(entry),
          ),
        )
        .where((summary) => summary.id.isNotEmpty)
        .toList(growable: false);
    _memoryCache[userId] = cached;
    return cached;
  }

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

    final existing = await _findConversation(
      userId,
      otherUserId,
      itemId: itemId,
      rentalId: transactionType == 'rent' ? transactionId : null,
      purchaseId: transactionType == 'sale' ? transactionId : null,
    );
    if (existing != null) return existing;

    final conversation = await _insertConversation(
      itemId: itemId,
      transactionId: transactionId,
      transactionType: transactionType,
    );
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
      purchaseId: transactionType == 'sale' ? transactionId : null,
      conversationId: conversationId,
    );

    return conversationId;
  }

  Stream<List<ChatMessage>> watchMessages(String conversationId) {
    return _supabase
        .from('messages')
        .stream(primaryKey: ['id'])
        .eq('conversation_id', conversationId)
        .order('created_at', ascending: true)
        .map(
          (rows) => rows
              .map((row) => ChatMessage.fromJson(row))
              .toList(growable: false),
        );
  }

  Future<void> sendMessage({
    required String conversationId,
    required String content,
    String? attachmentUrl,
    String? attachmentType,
  }) async {
    final senderId = currentUserId;
    final trimmed = content.trim();
    if (senderId == null) {
      throw Exception('You must be signed in to send messages.');
    }
    if (trimmed.isEmpty && (attachmentUrl == null || attachmentUrl.isEmpty)) {
      return;
    }

    await _supabase.from('messages').insert({
      'conversation_id': conversationId,
      'sender_id': senderId,
      'content': trimmed.isEmpty ? (attachmentType == 'image' ? '📷 Photo' : '📎 File') : trimmed,
      'attachment_url': attachmentUrl,
      'attachment_type': attachmentType,
      'status': 'sent',
    });
    await _supabase
        .from('conversations')
        .update({'updated_at': DateTime.now().toIso8601String()})
        .eq('id', conversationId);

    final otherUserId = await _otherParticipantId(conversationId, senderId);
    if (otherUserId != null) {
      final preview = attachmentUrl != null
          ? 'Sent an attachment'
          : 'New message: $trimmed';
      await _notificationRepository.createNotification(
        userId: otherUserId,
        type: 'new_message',
        content: preview,
        actorId: senderId,
        conversationId: conversationId,
      );
    }
  }

  Future<String> uploadChatAttachment({
    required String conversationId,
    required File file,
    required String attachmentType,
  }) async {
    final senderId = currentUserId;
    if (senderId == null) {
      throw Exception('You must be signed in to send attachments.');
    }

    final storage = _supabase.storage.from('chat-attachments');
    final fileName = file.path.split(RegExp(r'[\\/]')).last;
    final sanitized = fileName.replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_');
    final path =
        '$senderId/$conversationId/${DateTime.now().microsecondsSinceEpoch}_$sanitized';

    await storage.upload(
      path,
      file,
      fileOptions: FileOptions(
        upsert: false,
        contentType: attachmentType,
      ),
    );

    return storage.getPublicUrl(path);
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

    final summaries = (await Future.wait(
      conversationIds.map((conversationId) {
        return _fetchConversationSummaryForUser(conversationId, userId);
      }),
    ))
        .whereType<ConversationSummary>()
        .toList(growable: false);

    summaries.sort((a, b) {
      final aDate = a.lastMessageAt ?? DateTime.fromMillisecondsSinceEpoch(0);
      final bDate = b.lastMessageAt ?? DateTime.fromMillisecondsSinceEpoch(0);
      return bDate.compareTo(aDate);
    });
    await _saveConversationCache(userId, summaries);
    return summaries;
  }

  Future<ConversationSummary?> fetchConversationSummary(
    String conversationId,
  ) async {
    final userId = currentUserId;
    if (userId == null) return null;

    return _fetchConversationSummaryForUser(conversationId, userId);
  }

  Future<ConversationSummary?> _fetchConversationSummaryForUser(
    String conversationId,
    String userId,
  ) async {
    final participantIds = await _participantIds(conversationId);
    if (!participantIds.contains(userId)) return null;

    String? otherId;
    for (final participantId in participantIds) {
      if (participantId != userId) {
        otherId = participantId;
        break;
      }
    }
    if (otherId == null) return null;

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

    return ConversationSummary(
      id: conversationId,
      participantId: otherId,
      participantName: profile['full_name']?.toString() ?? 'Student',
      participantAvatar:
          profile['avatar_url']?.toString() ??
          'https://ui-avatars.com/api/?name=Student',
      lastMessage: lastMessage?['content']?.toString() ?? 'No messages yet',
      lastMessageAt:
          DateTime.tryParse(lastMessage?['created_at']?.toString() ?? '')
              ?.toLocal(),
      unreadCount: (unreadRows as List).length,
    );
  }

  Future<ConversationSummary?> findConversationSummary({
    required String otherUserId,
    String? itemId,
    String? rentalId,
    String? purchaseId,
  }) async {
    final userId = currentUserId;
    if (userId == null) return null;

    final conversationId = await _findConversation(
      userId,
      otherUserId,
      itemId: itemId,
      rentalId: rentalId,
      purchaseId: purchaseId,
    );
    if (conversationId == null) return null;

    return fetchConversationSummary(conversationId);
  }

  Stream<List<ConversationSummary>> watchConversations() async* {
    final userId = currentUserId;
    if (userId == null) {
      yield const [];
      return;
    }

    final cached = await getCachedConversations();
    if (cached.isNotEmpty) yield cached;

    final fresh = await fetchConversations();
    if (cached.isEmpty || !_sameConversationSnapshot(cached, fresh)) {
      yield fresh;
    }

    yield* _supabase
        .from('messages')
        .stream(primaryKey: ['id'])
        .order('created_at', ascending: false)
        .asyncMap((_) => fetchConversations());
  }

  Future<void> _saveConversationCache(
    String userId,
    List<ConversationSummary> summaries,
  ) async {
    _memoryCache[userId] = summaries;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      '$_cachePrefix$userId',
      jsonEncode(summaries.map((summary) => summary.toCache()).toList()),
    );
  }

  bool _sameConversationSnapshot(
    List<ConversationSummary> first,
    List<ConversationSummary> second,
  ) {
    if (first.length != second.length) return false;
    for (var index = 0; index < first.length; index++) {
      final a = first[index];
      final b = second[index];
      if (a.id != b.id ||
          a.lastMessage != b.lastMessage ||
          a.lastMessageAt != b.lastMessageAt ||
          a.unreadCount != b.unreadCount) {
        return false;
      }
    }
    return true;
  }

  Future<String?> _findConversation(
    String userId,
    String otherUserId, {
    String? itemId,
    String? rentalId,
    String? purchaseId,
  }) async {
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
        if (itemId != null || rentalId != null || purchaseId != null) {
          final conversation = await _conversationMetadata(conversationId);
          final matchesItem =
              itemId == null || conversation['item_id']?.toString() == itemId;
          final matchesRental =
              rentalId == null ||
              conversation['rental_id']?.toString() == rentalId;
          final matchesPurchase =
              purchaseId == null ||
              conversation['purchase_id']?.toString() == purchaseId;
          if (!matchesItem || !matchesRental || !matchesPurchase) continue;
        }
        return conversationId;
      }
    }
    return null;
  }

  Future<List<String>> _participantIds(String conversationId) async {
    final participants = await _supabase
        .from('conversation_participants')
        .select('user_id')
        .eq('conversation_id', conversationId);
    return (participants as List)
        .map((participant) => (participant as Map)['user_id']?.toString())
        .whereType<String>()
        .toList(growable: false);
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

  Future<Map<String, dynamic>> _conversationMetadata(
    String conversationId,
  ) async {
    try {
      final response = await _supabase
          .from('conversations')
          .select('item_id, rental_id, purchase_id')
          .eq('id', conversationId)
          .maybeSingle();
      return Map<String, dynamic>.from(response ?? const {});
    } on PostgrestException catch (error) {
      if (!_isMissingConversationMetadataColumn(error)) rethrow;
      return const {};
    }
  }

  Future<Map<String, dynamic>> _profileFor(String userId) async {
    final response = await _supabase
        .from('profiles')
        .select('full_name, avatar_url')
        .eq('id', userId)
        .maybeSingle();
    return Map<String, dynamic>.from(response ?? const {});
  }

  Future<Map<String, dynamic>> _insertConversation({
    required String itemId,
    required String? transactionId,
    required String transactionType,
  }) async {
    final updatedAt = DateTime.now().toIso8601String();
    final payload = {
      'item_id': itemId,
      'rental_id': transactionType == 'rent' ? transactionId : null,
      'purchase_id': transactionType == 'sale' ? transactionId : null,
      'updated_at': updatedAt,
    };

    try {
      return await _supabase
          .from('conversations')
          .insert(payload)
          .select('id')
          .single();
    } on PostgrestException catch (error) {
      if (!_isMissingConversationMetadataColumn(error)) rethrow;

      return await _supabase
          .from('conversations')
          .insert({'updated_at': updatedAt})
          .select('id')
          .single();
    }
  }

  bool _isMissingConversationMetadataColumn(PostgrestException error) {
    final message = error.message.toLowerCase();
    return error.code == 'PGRST204' &&
        message.contains('conversations') &&
        (message.contains('item_id') ||
            message.contains('rental_id') ||
            message.contains('purchase_id'));
  }
}

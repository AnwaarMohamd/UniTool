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
  }) : _supabase = supabase ?? Supabase.instance.client;

  final SupabaseClient _supabase;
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

  /// Create or get a conversation
  /// For Marketplace: pass rentalId (from rentals table)
  /// For Share Hub: pass needId (from campus_needs)
  Future<String> getOrCreateConversationWith({
    required String otherUserId,
    String? needId,
    String? rentalId,
    String? needTitle,
    String conversationType = 'marketplace',
  }) async {
    final userId = currentUserId;
    if (userId == null) {
      throw Exception('You must be signed in to start a conversation.');
    }
    if (userId == otherUserId) {
      throw Exception('You cannot message yourself.');
    }

    // Ensure consistent user ordering (user_1_id < user_2_id)
    final user1 = userId.compareTo(otherUserId) < 0 ? userId : otherUserId;
    final user2 = userId.compareTo(otherUserId) < 0 ? otherUserId : userId;

    // Try to find existing conversation
    final existing = await _supabase
        .from('conversations')
        .select('id')
        .eq('user_1_id', user1)
        .eq('user_2_id', user2)
        .maybeSingle();

    if (existing != null && existing['id'] != null) {
      return existing['id'].toString();
    }

    // Create new conversation
    final payload = <String, dynamic>{
      'user_1_id': user1,
      'user_2_id': user2,
      'type': conversationType,
      'updated_at': DateTime.now().toIso8601String(),
    };

    // Add need_id for Share Hub conversations
    if (needId != null && conversationType == 'share_hub') {
      payload['need_id'] = needId;
    }

    final conversation = await _supabase
        .from('conversations')
        .insert(payload)
        .select('id')
        .single();

    return conversation['id'].toString();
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

    // Update conversation's last_message and updated_at
    await _supabase
        .from('conversations')
        .update({
          'last_message': trimmed.isEmpty ? (attachmentType == 'image' ? '📷 Photo' : '📎 File') : trimmed,
          'last_message_at': DateTime.now().toIso8601String(),
          'updated_at': DateTime.now().toIso8601String(),
        })
        .eq('id', conversationId);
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

    // Fetch conversations where current user is either user_1 or user_2
    final conversations = await _supabase
        .from('conversations')
        .select()
        .or('user_1_id.eq.$userId,user_2_id.eq.$userId')
        .order('updated_at', ascending: false);

    if (conversations.isEmpty) return const [];

    final summaries = <ConversationSummary>[];
    for (final conv in conversations as List) {
      final summary = await _buildConversationSummary(conv, userId);
      if (summary != null) {
        summaries.add(summary);
      }
    }

    await _saveConversationCache(userId, summaries);
    return summaries;
  }

  Future<ConversationSummary?> fetchConversationSummary(
    String conversationId,
  ) async {
    final userId = currentUserId;
    if (userId == null) return null;

    final conv = await _supabase
        .from('conversations')
        .select()
        .eq('id', conversationId)
        .maybeSingle();

    if (conv == null) return null;
    return await _buildConversationSummary(conv, userId);
  }

  Future<ConversationSummary?> _buildConversationSummary(
    Map<String, dynamic> conv,
    String userId,
  ) async {
    final conversationId = conv['id']?.toString();
    if (conversationId == null) return null;

    // Determine the other participant
    final user1Id = conv['user_1_id']?.toString();
    final user2Id = conv['user_2_id']?.toString();
    final otherUserId = user1Id == userId ? user2Id : user1Id;

    if (otherUserId == null) return null;

    // Fetch participant profile
    final profile = await _profileFor(otherUserId);

    // Fetch last message
    final messages = await _supabase
        .from('messages')
        .select()
        .eq('conversation_id', conversationId)
        .order('created_at', ascending: false)
        .limit(1);

    final lastMessage = (messages as List).isEmpty
        ? null
        : Map<String, dynamic>.from(messages.first as Map);

    // Count unread messages
    final unreadRows = await _supabase
        .from('messages')
        .select('id')
        .eq('conversation_id', conversationId)
        .neq('sender_id', userId)
        .neq('status', 'read');

    // Fetch product info based on conversation type
    ProductChatInfo? productInfo;
    final convType = conv['type']?.toString() ?? 'marketplace';

    if (convType == 'share_hub') {
      // Share Hub conversation - fetch from campus_needs
      final needId = conv['need_id']?.toString();
      if (needId != null) {
        productInfo = await _fetchNeedInfo(needId);
      }
    } else {
      // Marketplace conversation - fetch from rentals/items
      final needOffer = await _supabase
          .from('need_offers')
          .select('rental_id, offer_type, price')
          .eq('conversation_id', conversationId)
          .maybeSingle();

      if (needOffer != null) {
        final rentalId = needOffer['rental_id']?.toString();
        if (rentalId != null) {
          productInfo = await _fetchRentalInfo(rentalId, needOffer);
        }
      }
    }

    return ConversationSummary(
      id: conversationId,
      participantId: otherUserId,
      participantName: profile['full_name']?.toString() ?? 'Student',
      participantAvatar:
          profile['avatar_url']?.toString() ??
          'https://ui-avatars.com/api/?name=Student',
      lastMessage: lastMessage?['content']?.toString() ?? 'No messages yet',
      lastMessageAt:
          DateTime.tryParse(lastMessage?['created_at']?.toString() ?? '')
              ?.toLocal(),
      unreadCount: (unreadRows as List).length,
      productChatInfo: productInfo,
    );
  }

  Future<ProductChatInfo?> _fetchNeedInfo(String needId) async {
    try {
      final need = await _supabase
          .from('campus_needs')
          .select('title, description, images, priority')
          .eq('id', needId)
          .maybeSingle();

      if (need == null) return null;

      return ProductChatInfo(
        productName: need['title']?.toString() ?? 'Need',
        productPrice: 0.0,
        productImage: (need['images'] as List?)?.firstOrNull?.toString(),
        offerType: need['priority']?.toString(),
      );
    } on PostgrestException catch (e) {
      if (e.code != '42P01' && !e.message.contains('does not exist')) {
        rethrow;
      }
      return null;
    }
  }

  Future<ProductChatInfo?> _fetchRentalInfo(
    String rentalId,
    Map<String, dynamic> needOffer,
  ) async {
    try {
      final rental = await _supabase
          .from('rentals')
          .select('item_id, price, start_date, end_date')
          .eq('id', rentalId)
          .maybeSingle();

      if (rental == null) return null;

      final itemId = rental['item_id']?.toString();
      if (itemId == null) return null;

      // Fetch item details
      final item = await _supabase
          .from('items')
          .select('name, price, images, type')
          .eq('id', itemId)
          .maybeSingle();

      if (item == null) return null;

      return ProductChatInfo(
        productName: item['name']?.toString() ?? 'Item',
        productPrice: (item['price'] is num) ? (item['price'] as num).toDouble() : 0.0,
        productImage: (item['images'] as List?)?.firstOrNull?.toString(),
        offerType: needOffer['offer_type']?.toString() ?? 'Rental',
      );
    } on PostgrestException catch (e) {
      if (e.code != '42P01' && !e.message.contains('does not exist')) {
        rethrow;
      }
      return null;
    }
  }

  Future<ConversationSummary?> findConversationSummary({
    required String otherUserId,
    String? needId,
    String? rentalId,
  }) async {
    final userId = currentUserId;
    if (userId == null) return null;

    // Ensure consistent user ordering
    final user1 = userId.compareTo(otherUserId) < 0 ? userId : otherUserId;
    final user2 = userId.compareTo(otherUserId) < 0 ? otherUserId : userId;

    // Find conversation between these two users
    final conv = await _supabase
        .from('conversations')
        .select()
        .eq('user_1_id', user1)
        .eq('user_2_id', user2)
        .maybeSingle();

    if (conv == null) return null;

    final conversationId = conv['id']?.toString();
    if (conversationId == null) return null;

    // Verify the conversation matches the requested context
    final convType = conv['type']?.toString() ?? 'marketplace';
    
    if (convType == 'share_hub' && needId != null) {
      final convNeedId = conv['need_id']?.toString();
      if (convNeedId != needId) return null;
    } else if (convType == 'marketplace' && rentalId != null) {
      // Check if this conversation is linked to the rental
      final needOffer = await _supabase
          .from('need_offers')
          .select('id')
          .eq('conversation_id', conversationId)
          .eq('rental_id', rentalId)
          .maybeSingle();
      if (needOffer == null) return null;
    }

    return await fetchConversationSummary(conversationId);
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
        .from('conversations')
        .stream(primaryKey: ['id'])
        .asyncMap((_) => fetchConversations());
  }

  Stream<ConversationSummary?> watchConversationSummary(String conversationId) async* {
    final userId = currentUserId;
    if (userId == null) {
      yield null;
      return;
    }

    // Emit initial value
    yield await fetchConversationSummary(conversationId);

    // Listen for message changes and emit updated summary
    yield* _supabase
        .from('messages')
        .stream(primaryKey: ['id'])
        .eq('conversation_id', conversationId)
        .asyncMap((_) => fetchConversationSummary(conversationId));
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
          a.unreadCount != b.unreadCount ||
          a.productChatInfo?.productName != b.productChatInfo?.productName) {
        return false;
      }
    }
    return true;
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
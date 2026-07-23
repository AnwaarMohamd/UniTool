import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

import '../../notifications/data/notification_repository.dart';
import 'conversation_model.dart';

class MessagingRepository {
  MessagingRepository({
    SupabaseClient? supabase,
    NotificationRepository? notificationRepository,
  }) : _supabase = supabase ?? Supabase.instance.client;

  final SupabaseClient _supabase;
  static const Uuid _uuid = Uuid();
  static final Map<String, List<ConversationSummary>> _memoryCache = {};
  static final ValueNotifier<int> unreadConversationCount = ValueNotifier<int>(
    0,
  );
  static bool? _messageAttachmentsSupported;
  static const String _cachePrefix = 'conversation_summaries_';
  static const String paymentWelcomeMessage =
      'Your payment was successful! You can now use this chat to arrange the pickup location, pickup time, and any other details regarding this item.';
  static const String _paymentWelcomeMessageTail =
      'You can now use this chat to arrange the pickup location, pickup time, and any other details regarding this item.';

  String? get currentUserId => _supabase.auth.currentUser?.id;

  Future<List<ConversationSummary>> getCachedConversations() async {
    final userId = currentUserId;
    if (userId == null) {
      _publishUnreadCountValue(0);
      return const [];
    }

    final memory = _memoryCache[userId];
    if (memory != null) {
      _publishUnreadCount(memory);
      return memory;
    }

    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString('$_cachePrefix$userId');
    if (raw == null || raw.isEmpty) {
      _publishUnreadCountValue(0);
      return const [];
    }

    final decoded = jsonDecode(raw);
    if (decoded is! List) {
      _publishUnreadCountValue(0);
      return const [];
    }

    final cached = decoded
        .whereType<Map>()
        .map(
          (entry) =>
              ConversationSummary.fromCache(Map<String, dynamic>.from(entry)),
        )
        .where((summary) => summary.id.isNotEmpty)
        .toList(growable: false);
    _memoryCache[userId] = cached;
    _publishUnreadCount(cached);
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
    bool createPaymentWelcomeMessage = false,
    String? paymentItemName,
    double? paymentTotal,
  }) async {
    final userId = currentUserId;
    debugPrint(
      '[Messaging] getOrCreateConversationWith entered: currentUserId=$userId, otherUserId=$otherUserId, '
      'needId=$needId, rentalId=$rentalId, conversationType=$conversationType, '
      'createPaymentWelcomeMessage=$createPaymentWelcomeMessage',
    );
    if (userId == null) {
      debugPrint('[Messaging] abort: current user is null');
      throw Exception('You must be signed in to start a conversation.');
    }
    if (userId == otherUserId) {
      debugPrint(
        '[Messaging] abort: current user matches other user ($userId)',
      );
      throw Exception('You cannot message yourself.');
    }

    // Ensure consistent user ordering (user_1_id < user_2_id)
    final user1 = userId.compareTo(otherUserId) < 0 ? userId : otherUserId;
    final user2 = userId.compareTo(otherUserId) < 0 ? otherUserId : userId;

    try {
      // Try to find existing conversation
      debugPrint(
        '[Messaging] querying conversations by participant pair: user_1_id=$user1, user_2_id=$user2',
      );
      debugPrint(
        '[Messaging] existing conversation SELECT starting: conversations.select(id)'
        '.eq(user_1_id, $user1).eq(user_2_id, $user2).maybeSingle()',
      );
      final Map<String, dynamic>? existing;
      try {
        existing = await _supabase
            .from('conversations')
            .select('id')
            .eq('user_1_id', user1)
            .eq('user_2_id', user2)
            .maybeSingle();
      } on PostgrestException catch (error) {
        _logSupabaseError(
          'existing conversation SELECT failed: conversations.select(id)'
          '.eq(user_1_id, $user1).eq(user_2_id, $user2).maybeSingle()',
          error,
        );
        rethrow;
      }

      String conversationId;
      if (existing != null && existing['id'] != null) {
        conversationId = existing['id'].toString();
        debugPrint(
          '[Messaging] existing conversation found: conversationId=$conversationId',
        );
      } else {
        // Create new conversation
        conversationId = _uuid.v4();
        final payload = <String, dynamic>{
          'id': conversationId,
          'user_1_id': user1,
          'user_2_id': user2,
          'type': conversationType,
          'updated_at': DateTime.now().toIso8601String(),
        };

        // Add need_id for Share Hub conversations
        if (needId != null && conversationType == 'share_hub') {
          payload['need_id'] = needId;
        }

        debugPrint(
          '[Messaging] plain INSERT starting: conversations.insert($payload)',
        );
        try {
          await _supabase.from('conversations').insert(payload);
        } on PostgrestException catch (error) {
          _logSupabaseError(
            'plain INSERT failed: conversations.insert($payload)',
            error,
          );
          rethrow;
        }
        debugPrint(
          '[Messaging] plain INSERT success: conversationId=$conversationId',
        );
      }

      await _ensureConversationParticipant(conversationId, userId);
      await _ensureConversationParticipant(conversationId, otherUserId);
      debugPrint(
        '[Messaging] participants inserted/verified: conversationId=$conversationId, '
        'currentUserId=$userId, otherUserId=$otherUserId',
      );

      debugPrint(
        '[Messaging] post-participant SELECT starting: conversations.select(id).eq(id, $conversationId).single()',
      );
      try {
        final createdConversation = await _supabase
            .from('conversations')
            .select('id')
            .eq('id', conversationId)
            .single();
        conversationId = createdConversation['id'].toString();
        debugPrint(
          '[Messaging] post-participant SELECT success: conversationId=$conversationId',
        );
      } on PostgrestException catch (error) {
        _logSupabaseError(
          'post-participant SELECT failed: conversations.select(id).eq(id, $conversationId).single()',
          error,
        );
        rethrow;
      }

      if (createPaymentWelcomeMessage) {
        debugPrint(
          '[Messaging] payment welcome message step starting: conversationId=$conversationId',
        );
        await _ensurePaymentWelcomeMessage(
          conversationId,
          userId,
          itemName: paymentItemName ?? needTitle,
          total: paymentTotal,
        );
        debugPrint(
          '[Messaging] payment welcome message step complete: conversationId=$conversationId',
        );
      }

      debugPrint(
        '[Messaging] returning conversationId=$conversationId from getOrCreateConversationWith',
      );
      return conversationId;
    } on PostgrestException catch (error) {
      _logSupabaseError('getOrCreateConversationWith failed', error);
      rethrow;
    }
  }

  Future<void> _ensureConversationParticipant(
    String conversationId,
    String userId,
  ) async {
    debugPrint(
      '[Messaging] ensuring conversation_participant: conversationId=$conversationId, userId=$userId',
    );
    debugPrint(
      '[Messaging] participant SELECT starting: conversation_participants.select(conversation_id)'
      '.eq(conversation_id, $conversationId).eq(user_id, $userId).maybeSingle()',
    );
    final Map<String, dynamic>? existing;
    try {
      existing = await _supabase
          .from('conversation_participants')
          .select('conversation_id')
          .eq('conversation_id', conversationId)
          .eq('user_id', userId)
          .maybeSingle();
    } on PostgrestException catch (error) {
      _logSupabaseError(
        'participant SELECT failed: conversation_participants.select(conversation_id)'
        '.eq(conversation_id, $conversationId).eq(user_id, $userId).maybeSingle()',
        error,
      );
      rethrow;
    }

    if (existing != null) {
      debugPrint(
        '[Messaging] conversation_participant already exists for conversationId=$conversationId, userId=$userId',
      );
      return;
    }

    final payload = {'conversation_id': conversationId, 'user_id': userId};
    debugPrint(
      '[Messaging] participant INSERT starting: conversation_participants.insert($payload)',
    );
    try {
      await _supabase.from('conversation_participants').insert(payload);
    } on PostgrestException catch (error) {
      _logSupabaseError(
        'participant INSERT failed: conversation_participants.insert($payload)',
        error,
      );
      rethrow;
    }
    debugPrint(
      '[Messaging] conversation_participant insert success: conversationId=$conversationId, userId=$userId',
    );
  }

  Future<void> _ensurePaymentWelcomeMessage(
    String conversationId,
    String senderId, {
    String? itemName,
    double? total,
  }) async {
    debugPrint(
      '[Messaging] ensuring payment welcome message: conversationId=$conversationId, senderId=$senderId',
    );
    final content = _paymentWelcomeMessageFor(itemName: itemName, total: total);
    final existing = await _supabase
        .from('messages')
        .select('id, content')
        .eq('conversation_id', conversationId)
        .ilike('content', '%$_paymentWelcomeMessageTail')
        .limit(1)
        .maybeSingle();

    if (existing != null) {
      if (existing['content'] != content) {
        await _supabase
            .from('messages')
            .update({'content': content})
            .eq('id', existing['id'].toString());
        await _supabase
            .from('conversations')
            .update({
              'last_message': content,
              'last_message_at': DateTime.now().toIso8601String(),
              'updated_at': DateTime.now().toIso8601String(),
            })
            .eq('id', conversationId);
      }
      debugPrint(
        '[Messaging] payment welcome message already exists for conversationId=$conversationId',
      );
      return;
    }

    final now = DateTime.now().toIso8601String();
    await _supabase.from('messages').insert({
      'conversation_id': conversationId,
      'sender_id': senderId,
      'content': content,
      'status': 'sent',
    });
    debugPrint(
      '[Messaging] payment welcome message insert success for conversationId=$conversationId',
    );
    await _supabase
        .from('conversations')
        .update({
          'last_message': content,
          'last_message_at': now,
          'updated_at': now,
        })
        .eq('id', conversationId);
    debugPrint(
      '[Messaging] conversation metadata updated with welcome message for conversationId=$conversationId',
    );
  }

  String _paymentWelcomeMessageFor({String? itemName, double? total}) {
    final name = itemName?.trim();
    if (name == null || name.isEmpty || total == null) {
      return paymentWelcomeMessage;
    }
    return 'Your payment for $name has been successful! 💸\n'
        'Total: EGP ${total.toStringAsFixed(2)}.\n\n'
        '$_paymentWelcomeMessageTail';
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

  Future<bool> isConversationUnlocked(String conversationId) async {
    final userId = currentUserId;
    if (userId == null) return false;

    final existing = await _supabase
        .from('messages')
        .select('id')
        .eq('conversation_id', conversationId)
        .ilike('content', '%$_paymentWelcomeMessageTail')
        .limit(1)
        .maybeSingle();

    return existing != null;
  }

  Future<bool> supportsMessageAttachments() async {
    final cached = _messageAttachmentsSupported;
    if (cached != null) return cached;

    try {
      await _supabase
          .from('messages')
          .select('attachment_url, attachment_type')
          .limit(1);
      _messageAttachmentsSupported = true;
      return true;
    } on PostgrestException catch (error) {
      if (error.code == '42703' ||
          error.message.contains('attachment_url') ||
          error.message.contains('attachment_type')) {
        debugPrint(
          '[Messaging] message attachment columns are not available; attachment UI will be disabled.',
        );
        _messageAttachmentsSupported = false;
        return false;
      }
      rethrow;
    }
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

    final hasAttachment = attachmentUrl != null && attachmentUrl.isNotEmpty;
    final attachmentsSupported = hasAttachment
        ? await supportsMessageAttachments()
        : false;
    final normalizedAttachmentType = attachmentType?.toLowerCase() ?? '';
    final fallbackContent = normalizedAttachmentType.startsWith('image')
        ? 'Photo'
        : 'File';
    final messageContent = trimmed.isEmpty ? fallbackContent : trimmed;
    final payload = <String, dynamic>{
      'conversation_id': conversationId,
      'sender_id': senderId,
      'content': hasAttachment && !attachmentsSupported
          ? '$messageContent: $attachmentUrl'
          : messageContent,
      'status': 'sent',
    };

    if (hasAttachment && attachmentsSupported) {
      payload['attachment_url'] = attachmentUrl;
      payload['attachment_type'] = attachmentType;
    }

    await _supabase.from('messages').insert(payload);

    // Update conversation's last_message and updated_at
    await _supabase
        .from('conversations')
        .update({
          'last_message': payload['content'],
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
      fileOptions: FileOptions(upsert: false, contentType: attachmentType),
    );

    return storage.getPublicUrl(path);
  }

  Future<void> markConversationRead(String conversationId) async {
    final userId = currentUserId;
    if (userId == null) return;

    try {
      await markConversationReadLocally(conversationId);
      await _supabase
          .from('messages')
          .update({'status': 'read'})
          .eq('conversation_id', conversationId)
          .neq('sender_id', userId)
          .neq('status', 'read');
      await _refreshCachedConversation(conversationId, userId);
      await refreshUnreadConversationCount();
    } catch (error) {
      debugPrint(
        '[Messaging] markConversationRead failed for $conversationId: $error',
      );
    }
  }

  Future<void> markConversationReadLocally(
    String conversationId, {
    int unreadCountHint = 0,
  }) async {
    final userId = currentUserId;
    if (userId == null) return;

    final cached = _memoryCache[userId];
    if (cached == null || cached.isEmpty) {
      if (unreadCountHint > 0) {
        _publishUnreadCountValue(
          (unreadConversationCount.value - unreadCountHint).clamp(0, 1 << 31),
        );
      }
      return;
    }

    var foundConversation = false;
    final updated = cached
        .map((summary) {
          if (summary.id != conversationId) return summary;
          foundConversation = true;
          return summary.copyWith(unreadCount: 0);
        })
        .toList(growable: false);
    if (!foundConversation && unreadCountHint > 0) {
      _publishUnreadCountValue(
        (unreadConversationCount.value - unreadCountHint).clamp(0, 1 << 31),
      );
      return;
    }
    await _saveConversationCache(userId, updated);
  }

  Future<List<ConversationSummary>> fetchConversations() async {
    final userId = currentUserId;
    if (userId == null) {
      _publishUnreadCountValue(0);
      return const [];
    }

    // Fetch conversations where current user is either user_1 or user_2
    final conversations = await _supabase
        .from('conversations')
        .select()
        .or('user_1_id.eq.$userId,user_2_id.eq.$userId')
        .order('updated_at', ascending: false);

    if (conversations.isEmpty) {
      await _saveConversationCache(userId, const []);
      return const [];
    }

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

  Future<void> refreshUnreadConversationCount() async {
    try {
      await fetchConversations();
    } catch (error) {
      debugPrint('[Messaging] unread count refresh failed: $error');
    }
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
      final needId = conv['need_id']?.toString();
      if (needId != null) {
        productInfo = await _fetchShareHubProductInfo(conversationId, needId);
      }
    } else {
      // Marketplace conversation - fetch from rentals/items
      final needOffer = await _supabase
          .from('need_offers')
          .select('rental_id, offer_type, price, message, image_url')
          .eq('conversation_id', conversationId)
          .maybeSingle();

      if (needOffer != null) {
        final rentalId = needOffer['rental_id']?.toString();
        if (rentalId != null) {
          productInfo = await _fetchRentalInfo(rentalId, needOffer);
        } else {
          productInfo = _productInfoFromNeedOffer(needOffer);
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
      lastMessageAt: DateTime.tryParse(
        lastMessage?['created_at']?.toString() ?? '',
      )?.toLocal(),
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

  Future<ProductChatInfo?> _fetchShareHubProductInfo(
    String conversationId,
    String needId,
  ) async {
    try {
      final offers = await _supabase
          .from('need_offers')
          .select('message, price, image_url, offer_type')
          .eq('conversation_id', conversationId)
          .limit(1);

      var offer = (offers as List).isNotEmpty
          ? Map<String, dynamic>.from(offers.first as Map)
          : null;

      if (offer == null) {
        final needOffers = await _supabase
            .from('need_offers')
            .select('message, price, image_url, offer_type, status')
            .eq('need_id', needId)
            .inFilter('status', ['accepted', 'pending'])
            .order('updated_at', ascending: false)
            .limit(1);
        offer = (needOffers as List).isNotEmpty
            ? Map<String, dynamic>.from(needOffers.first as Map)
            : null;
      }

      if (offer != null) {
        return _productInfoFromNeedOffer(offer);
      }

      return _fetchNeedInfo(needId);
    } on PostgrestException catch (e) {
      if (e.code != '42P01' && !e.message.contains('does not exist')) {
        rethrow;
      }
      return _fetchNeedInfo(needId);
    }
  }

  ProductChatInfo _productInfoFromNeedOffer(Map<String, dynamic> offer) {
    return ProductChatInfo(
      productName: offer['message']?.toString() ?? 'UniShare offer',
      productPrice: (offer['price'] is num)
          ? (offer['price'] as num).toDouble()
          : double.tryParse(offer['price']?.toString() ?? '') ?? 0.0,
      productImage: offer['image_url']?.toString(),
      offerType: offer['offer_type']?.toString(),
    );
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
        productPrice: (item['price'] is num)
            ? (item['price'] as num).toDouble()
            : 0.0,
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

  Stream<List<ConversationSummary>> watchConversations() {
    final userId = currentUserId;
    if (userId == null) {
      return Stream.value(const []);
    }

    late final StreamController<List<ConversationSummary>> controller;
    StreamSubscription<List<Map<String, dynamic>>>? messageSubscription;
    StreamSubscription<List<Map<String, dynamic>>>? conversationSubscription;
    Timer? refreshDebounce;
    List<ConversationSummary>? lastSnapshot;

    Future<void> emitFresh({bool force = false}) async {
      try {
        final fresh = await fetchConversations();
        if (controller.isClosed) return;
        final previous = lastSnapshot;
        if (force ||
            previous == null ||
            !_sameConversationSnapshot(previous, fresh)) {
          lastSnapshot = fresh;
          controller.add(fresh);
        }
      } catch (error, stackTrace) {
        if (!controller.isClosed) controller.addError(error, stackTrace);
      }
    }

    void scheduleRefresh() {
      refreshDebounce?.cancel();
      refreshDebounce = Timer(
        const Duration(milliseconds: 250),
        () => emitFresh(),
      );
    }

    controller = StreamController<List<ConversationSummary>>(
      onListen: () async {
        try {
          final cached = await getCachedConversations();
          if (cached.isNotEmpty && !controller.isClosed) {
            lastSnapshot = cached;
            controller.add(cached);
          }
          await emitFresh(force: cached.isEmpty);

          messageSubscription = _supabase
              .from('messages')
              .stream(primaryKey: ['id'])
              .listen((_) => scheduleRefresh(), onError: controller.addError);
          conversationSubscription = _supabase
              .from('conversations')
              .stream(primaryKey: ['id'])
              .listen((_) => scheduleRefresh(), onError: controller.addError);
        } catch (error, stackTrace) {
          if (!controller.isClosed) controller.addError(error, stackTrace);
        }
      },
      onCancel: () async {
        refreshDebounce?.cancel();
        await messageSubscription?.cancel();
        await conversationSubscription?.cancel();
      },
    );

    return controller.stream;
  }

  Future<void> _refreshCachedConversation(
    String conversationId,
    String userId,
  ) async {
    final cached = _memoryCache[userId];
    if (cached == null || cached.isEmpty) return;

    final updatedSummary = await fetchConversationSummary(conversationId);
    if (updatedSummary == null) return;

    final updated = cached
        .map(
          (summary) => summary.id == conversationId ? updatedSummary : summary,
        )
        .toList(growable: false);
    await _saveConversationCache(userId, updated);
  }

  Stream<ConversationSummary?> watchConversationSummary(
    String conversationId,
  ) async* {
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
    _publishUnreadCount(summaries);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      '$_cachePrefix$userId',
      jsonEncode(summaries.map((summary) => summary.toCache()).toList()),
    );
  }

  static void _publishUnreadCount(List<ConversationSummary> summaries) {
    final count = summaries.fold<int>(
      0,
      (total, summary) => total + summary.unreadCount,
    );
    _publishUnreadCountValue(count);
  }

  static void _publishUnreadCountValue(int count) {
    if (SchedulerBinding.instance.schedulerPhase == SchedulerPhase.idle) {
      _setUnreadCount(count);
      return;
    }
    SchedulerBinding.instance.addPostFrameCallback((_) {
      _setUnreadCount(count);
    });
  }

  static void _setUnreadCount(int count) {
    if (unreadConversationCount.value != count) {
      unreadConversationCount.value = count;
    }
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

  void _logSupabaseError(String action, PostgrestException error) {
    debugPrint(
      '[Messaging] $action: code=${error.code}, message=${error.message}, '
      'details=${error.details}, hint=${error.hint}',
    );
  }
}

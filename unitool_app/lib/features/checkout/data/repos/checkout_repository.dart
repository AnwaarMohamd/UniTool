// lib/features/checkout/data/repos/checkout_repository.dart
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../home/data/models/home_tool_model.dart';
import '../../../messaging/data/messaging_repository.dart';
import '../../../notifications/data/notification_repository.dart';
import '../models/rental_request_model.dart';
import '../../../share_hub/domain/entities/share_hub_offer.dart';

class CheckoutRepository {
  CheckoutRepository({
    SupabaseClient? supabaseClient,
    MessagingRepository? messagingRepository,
    NotificationRepository? notificationRepository,
  }) : _supabaseClient = supabaseClient ?? Supabase.instance.client,
        _messagingRepository = messagingRepository ?? MessagingRepository(),
        _notificationRepository =
            notificationRepository ?? NotificationRepository();

  final SupabaseClient _supabaseClient;
  final MessagingRepository _messagingRepository;
  final NotificationRepository _notificationRepository;

  // ============================================
  // EXISTING METHODS (Unchanged)
  // ============================================

  /// Inserts a rental record, creates a conversation, and sends a notification.
  /// Returns the DB-generated IDs on success.
  Future<CheckoutTransactionResult> processRentalPayment({
    required RentalRequestModel rentalRequest,
    required ToolModel tool,
    required String userEmail,
  }) async {
    final user = _supabaseClient.auth.currentUser;
    if (user == null) {
      throw Exception('You must be signed in to rent this item.');
    }

    if (tool.ownerId == null || tool.ownerId == user.id) {
      throw Exception('You cannot rent your own item.');
    }

    // 1️⃣ Insert rental record into DB
    final rentalData = {
      'item_id': rentalRequest.toolId,
      'renter_id': user.id,
      'owner_id': tool.ownerId,
      'borrower_id': user.id,
      'lender_id': tool.ownerId,
      'start_date': rentalRequest.startDate.toIso8601String().split('T').first,
      'end_date': rentalRequest.endDate.toIso8601String().split('T').first,
      'price': rentalRequest.totalAmount,
      'total_price': rentalRequest.totalAmount,
      'status': 'active',
    };

    final rental = await _supabaseClient
        .from('rentals')
        .insert(rentalData)
        .select('id')
        .single();
    final rentalId = rental['id'].toString();

    // 2️⃣ Mark item as unavailable (the DB trigger also does this, but being explicit is harmless)
    try {
      await _supabaseClient
          .from('items')
          .update({'available': false})
          .eq('id', tool.id);
    } catch (_) {}

    // 3️⃣ Create conversation
    String conversationId;
    try {
      conversationId = await _messagingRepository
          .getOrCreateConversationWith(
            otherUserId: tool.ownerId!,
            rentalId: rentalId,
            conversationType: 'marketplace',
          );
    } catch (_) {
      conversationId = 'conv_${DateTime.now().millisecondsSinceEpoch}';
    }

    // 4️⃣ Send notification (non-blocking)
    try {
      await _notificationRepository.createNotification(
        userId: tool.ownerId!,
        type: 'rental_request',
        content: 'New rental received for ${tool.title}.',
        actorId: user.id,
        itemId: tool.id,
        rentalId: rentalId,
        conversationId: conversationId,
      );
    } catch (_) {}

    return CheckoutTransactionResult(
      transactionId: rentalId,
      conversationId: conversationId,
    );
  }

  /// Records a purchase, updates item availability, creates a conversation,
  /// and sends a notification.
  /// Inserts into the `purchases` table (created by migration 20260627_marketplace_fixes.sql).
  Future<CheckoutTransactionResult> processPurchase({
    required ToolModel tool,
    required String userEmail,
  }) async {
    final user = _supabaseClient.auth.currentUser;
    if (user == null) {
      throw Exception('You must be signed in to buy this item.');
    }
    if (tool.ownerId == null || tool.ownerId!.isEmpty) {
      throw Exception('Seller information is missing for this item.');
    }
    if (tool.ownerId == user.id) {
      throw Exception('You cannot buy your own item.');
    }

    // 1️⃣ Insert purchase record into `transactions` (confirmed existing table).
    // Only sends columns that exist: item_id, buyer_id, owner_id.
    // (The `purchases` table is not present in this Supabase instance.)
    String purchaseId;
    try {
      final txn = await _supabaseClient
          .from('transactions')
          .insert({
            'item_id': tool.id,
            'buyer_id': user.id,
            'owner_id': tool.ownerId,
            // rental_id left null — this is a direct sale, not a rental
          })
          .select('id')
          .single();
      purchaseId = txn['id'].toString();
    } on PostgrestException catch (e) {
      // Surface the real Supabase error so it's visible in the UI
      throw Exception(
        'Could not record purchase (Supabase ${e.code}): ${e.message}',
      );
    }

    // 2️⃣ Mark item as unavailable
    try {
      await _supabaseClient
          .from('items')
          .update({'available': false})
          .eq('id', tool.id);
    } catch (e) {
      // Non-fatal — log but continue
      assert(() {
        // ignore: avoid_print
        print('[Checkout] items.available update failed: $e');
        return true;
      }());
    }

    // 3️⃣ Create conversation
    String conversationId;
    try {
      conversationId = await _messagingRepository
          .getOrCreateConversationWith(
            otherUserId: tool.ownerId!,
            rentalId: purchaseId,
            conversationType: 'marketplace',
          );
    } catch (e) {
      assert(() {
        // ignore: avoid_print
        print('[Checkout] Conversation creation failed: $e');
        return true;
      }());
      conversationId = 'conv_${DateTime.now().millisecondsSinceEpoch}';
    }

    // 4️⃣ Send notification (non-blocking)
    try {
      await _notificationRepository.createNotification(
        userId: tool.ownerId!,
        type: 'purchase_received',
        content: 'New purchase received for ${tool.title}.',
        actorId: user.id,
        itemId: tool.id,
        purchaseId: purchaseId,
        conversationId: conversationId,
      );
    } catch (_) {}

    return CheckoutTransactionResult(
      transactionId: purchaseId,
      conversationId: conversationId,
    );
  }

  // ============================================
  // NEW METHOD: Share Hub Payment
  // ============================================

  Future<CheckoutTransactionResult> processShareHubPayment({
    required String needId,
    required String offerId,
    required String buyerEmail,
    required String sellerId,
    required double amount,
    required OfferType offerType,
  }) async {
    final user = _supabaseClient.auth.currentUser;
    if (user == null) {
      throw Exception('You must be signed in to complete this transaction.');
    }

    if (user.id == sellerId) {
      throw Exception('You cannot transact with yourself.');
    }

    // Get need details (not currently used but kept for future use)
    // ignore: unused_local_variable
    String needDescription;
    try {
      final needResponse = await _supabaseClient
          .from('campus_needs')
          .select('description')
          .eq('id', needId)
          .single();
      needDescription = needResponse['description'] as String? ?? 'Unknown need';
    } catch (e) {
      needDescription = 'Unknown need';
    }

    // Get offer details
    String productName;
    try {
      final offerResponse = await _supabaseClient
          .from('campus_need_offers')
          .select('product_name')
          .eq('id', offerId)
          .single();
      productName = offerResponse['product_name'] as String? ?? 'Unknown product';
    } catch (e) {
      productName = 'Unknown product';
    }

    String transactionId;

    if (offerType == OfferType.sale) {
      // For ShareHub sales, the `purchases` table references items(id) via FK,
      // but campus_need_offers.id is NOT an items.id — so we skip that insert.
      // Instead, we use the offerId as the transaction reference and mark the
      // offer as accepted.
      transactionId = offerId;

      // ✅ Mark the campus_need_offer as accepted so the app shows the right state
      try {
        await _supabaseClient
            .from('campus_need_offers')
            .update({'status': 'accepted'})
            .eq('id', offerId);
      } on PostgrestException catch (e) {
        // Non-fatal: log the error but don't crash — payment already succeeded
        assert(() {
          // ignore: avoid_print
          print('[ShareHub Sale] offer status update failed (${e.code}): ${e.message}');
          return true;
        }());
      }
    } else {
      transactionId = 'rental_${DateTime.now().millisecondsSinceEpoch}';

      try {
        final rentalData = {
          'item_id': needId,
          'renter_id': user.id,
          'owner_id': sellerId,
          'borrower_id': user.id,
          'lender_id': sellerId,
          'start_date': DateTime.now().toIso8601String().split('T').first,
          'end_date': DateTime.now().add(const Duration(days: 7)).toIso8601String().split('T').first,
          'price': amount,
          'total_price': amount,
          'status': 'active',
        };

        final rental = await _supabaseClient
            .from('rentals')
            .insert(rentalData)
            .select('id')
            .single();

        transactionId = rental['id'].toString();
      } on PostgrestException catch (e) {
        assert(() {
          // ignore: avoid_print
          print('[ShareHub Rental] rentals insert failed (${e.code}): ${e.message}');
          return true;
        }());
        if (e.code != '42P01' && !e.message.contains('does not exist')) {
          rethrow;
        }
      }
    }

    // Create conversation
    String conversationId;
    try {
      conversationId = await _messagingRepository
          .getOrCreateConversationWith(
            otherUserId: sellerId,
            needId: needId,
            needTitle: productName,
            conversationType: 'share_hub',
          );
    } catch (e) {
      conversationId = 'conv_${DateTime.now().millisecondsSinceEpoch}';
    }

    // Send notification to seller (non-blocking)
    try {
      await _notificationRepository.createNotification(
        userId: sellerId,
        type: offerType == OfferType.sale ? 'purchase_received' : 'rental_request',
        content: 'New ${offerType.displayName.toLowerCase()} request for $productName.',
        actorId: user.id,
        itemId: needId,
        conversationId: conversationId,
      );
    } catch (e) {
      // Continue even if notification fails
    }

    return CheckoutTransactionResult(
      transactionId: transactionId,
      conversationId: conversationId,
    );
  }
}

class CheckoutTransactionResult {
  const CheckoutTransactionResult({
    required this.transactionId,
    required this.conversationId,
  });

  final String transactionId;
  final String conversationId;
}
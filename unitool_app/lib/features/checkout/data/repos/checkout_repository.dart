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

  Future<CheckoutTransactionResult> processRentalPayment({
    required RentalRequestModel rentalRequest,
    required ToolModel tool,
    required String userEmail,
  }) async {
    final user = _supabaseClient.auth.currentUser;
    if (user == null) {
      throw Exception('You must be signed in to rent this item.');
    }

    if (tool.ownerId == user.id) {
      throw Exception('You cannot rent your own item.');
    }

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

    await _supabaseClient
        .from('items')
        .update({'available': false})
        .eq('id', tool.id);

    final conversationId = await _messagingRepository
        .getOrCreateConversationWith(
          otherUserId: tool.ownerId!,
          itemId: tool.id,
          itemTitle: tool.title,
          transactionId: rentalId,
          transactionType: 'rent',
        );

    await _notificationRepository.createNotification(
      userId: tool.ownerId!,
      type: 'rental_request',
      content: 'New rental received for ${tool.title}.',
      actorId: user.id,
      itemId: tool.id,
      rentalId: rentalId,
      conversationId: conversationId,
    );

    return CheckoutTransactionResult(
      transactionId: rentalId,
      conversationId: conversationId,
    );
  }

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

    final purchaseData = {
      'item_id': tool.id,
      'buyer_id': user.id,
      'seller_id': tool.ownerId,
      'price': tool.price,
      'total_price': tool.price,
      'status': 'completed',
    };

    final purchase = await _supabaseClient
        .from('purchases')
        .insert(purchaseData)
        .select('id')
        .single();
    final purchaseId = purchase['id'].toString();

    await _supabaseClient
        .from('items')
        .update({'available': false})
        .eq('id', tool.id)
        .eq('listing_type', 'sale');

    final conversationId = await _messagingRepository
        .getOrCreateConversationWith(
          otherUserId: tool.ownerId!,
          itemId: tool.id,
          itemTitle: tool.title,
          transactionId: purchaseId,
          transactionType: 'sale',
        );

    await _notificationRepository.createNotification(
      userId: tool.ownerId!,
      type: 'purchase_received',
      content: 'New purchase received for ${tool.title}.',
      actorId: user.id,
      itemId: tool.id,
      purchaseId: purchaseId,
      conversationId: conversationId,
    );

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

    // Get need details for item_title
    final needResponse = await _supabaseClient
        .from('campus_needs')
        .select('description')
        .eq('id', needId)
        .single();

    final needDescription = needResponse['description'] as String? ?? 'Unknown need';

    // Get offer details
    final offerResponse = await _supabaseClient
        .from('campus_need_offers')
        .select('product_name')
        .eq('id', offerId)
        .single();

    final productName = offerResponse['product_name'] as String? ?? 'Unknown product';

    String transactionId;
    String transactionType;

    if (offerType == OfferType.sale) {
      // Use purchases table for Sale
      final purchaseData = {
        'item_id': needId, // Using need_id as item_id reference
        'buyer_id': user.id,
        'seller_id': sellerId,
        'price': amount,
        'total_price': amount,
        'status': 'completed',
      };

      final purchase = await _supabaseClient
          .from('purchases')
          .insert(purchaseData)
          .select('id')
          .single();
      
      transactionId = purchase['id'].toString();
      transactionType = 'sale';
    } else {
      // Use rentals table for Rental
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
      transactionType = 'rent';
    }

    // Create conversation
    final conversationId = await _messagingRepository
        .getOrCreateConversationWith(
          otherUserId: sellerId,
          itemId: needId,
          itemTitle: productName,
          transactionId: transactionId,
          transactionType: transactionType,
        );

    // Send notification to seller
    await _notificationRepository.createNotification(
      userId: sellerId,
      type: offerType == OfferType.sale ? 'purchase_received' : 'rental_request',
      content: 'New ${offerType.displayName.toLowerCase()} request for $productName.',
      actorId: user.id,
      itemId: needId,
      conversationId: conversationId,
    );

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
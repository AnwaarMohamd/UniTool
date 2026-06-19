// lib/features/orders_history/data/repos/orders_history_repository.dart
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../home/data/models/home_tool_model.dart';
import '../models/order_item_model.dart';

class OrdersHistoryRepository {
  OrdersHistoryRepository({SupabaseClient? supabaseClient})
    : _supabaseClient = supabaseClient ?? Supabase.instance.client;

  final SupabaseClient _supabaseClient;

  Future<List<OrderItemModel>> fetchUserOrdersHistory() async {
    final user = _supabaseClient.auth.currentUser;
    if (user == null) {
      throw Exception('You must be signed in to view your orders.');
    }

    final rentals = await _fetchRentals(user.id);
    final purchases = await _fetchPurchases(user.id);
    final itemIds = <String>{
      ...rentals.map(_itemIdFromRow).whereType<String>(),
      ...purchases.map(_itemIdFromRow).whereType<String>(),
    };
    final itemsById = await _fetchItemsById(itemIds);

    return [
      ...rentals.map((rental) {
        return OrderItemModel.fromRental(
          rental,
          itemsById[_itemIdFromRow(rental)],
        );
      }),
      ...purchases.map((purchase) {
        return OrderItemModel.fromPurchase(
          purchase,
          itemsById[_itemIdFromRow(purchase)],
        );
      }),
    ]..sort((a, b) => b.date.compareTo(a.date));
  }

  Future<ToolModel> fetchToolById(String itemId) async {
    if (itemId.isEmpty) {
      throw Exception('This order is missing its item reference.');
    }

    final response = await _supabaseClient
        .from('items')
        .select(
          '*, owner:profiles!owner_id(id, full_name, university, faculty, avatar_url)',
        )
        .eq('id', itemId)
        .maybeSingle();

    if (response == null) {
      throw Exception('This item is no longer available.');
    }

    return ToolModel.fromSupabase(Map<String, dynamic>.from(response));
  }

  Future<void> deleteRental(String rentalId) async {
    final user = _supabaseClient.auth.currentUser;
    if (user == null) {
      throw Exception('You must be signed in to delete a rental.');
    }
    if (rentalId.isEmpty) {
      throw Exception('This rental is missing its reference.');
    }

    final conversationIds = await _conversationIdsForRental(rentalId);
    if (conversationIds.isNotEmpty) {
      await _supabaseClient
          .from('messages')
          .delete()
          .inFilter('conversation_id', conversationIds);
      await _supabaseClient
          .from('conversation_participants')
          .delete()
          .inFilter('conversation_id', conversationIds);
      await _supabaseClient
          .from('conversations')
          .delete()
          .inFilter('id', conversationIds);
    }

    await _deleteRentalNotifications(rentalId);
    await _supabaseClient
        .from('rentals')
        .delete()
        .eq('id', rentalId)
        .or('borrower_id.eq.${user.id},renter_id.eq.${user.id}');
  }

  Future<void> returnRental(String rentalId) async {
    final user = _supabaseClient.auth.currentUser;
    if (user == null) {
      throw Exception('You must be signed in to return this item.');
    }
    if (rentalId.isEmpty) {
      throw Exception('This rental is missing its reference.');
    }

    await _supabaseClient.rpc('return_rental', params: {'p_rental_id': rentalId});
  }

  Future<List<Map<String, dynamic>>> _fetchRentals(String userId) async {
    final response = await _supabaseClient
        .from('rentals')
        .select()
        .eq('borrower_id', userId)
        .order('created_at', ascending: false);

    return _asRows(response).where(_isPaidRental).toList(growable: false);
  }

  Future<List<Map<String, dynamic>>> _fetchPurchases(String userId) async {
    for (final table in const ['orders', 'purchases']) {
      try {
        final response = await _supabaseClient
            .from(table)
            .select()
            .eq('buyer_id', userId)
            .order('created_at', ascending: false);
        return _asRows(response);
      } catch (_) {
        // Some projects have rentals only. In that case shopping stays empty.
      }
    }
    return const [];
  }

  Future<Map<String, Map<String, dynamic>>> _fetchItemsById(
    Set<String> itemIds,
  ) async {
    if (itemIds.isEmpty) return const {};

    final response = await _supabaseClient
        .from('items')
        .select()
        .inFilter('id', itemIds.toList());

    return {for (final row in _asRows(response)) row['id'].toString(): row};
  }

  String? _itemIdFromRow(Map<String, dynamic> row) {
    return row['item_id']?.toString() ?? row['tool_id']?.toString();
  }

  bool _isPaidRental(Map<String, dynamic> row) {
    final status = row['status']?.toString().trim().toLowerCase();
    final paymentStatus = row['payment_status']?.toString().trim().toLowerCase();
    const paidStatuses = {
      'active',
      'completed',
      'complete',
      'confirmed',
      'paid',
      'succeeded',
    };

    if (paymentStatus != null && paymentStatus.isNotEmpty) {
      return paidStatuses.contains(paymentStatus);
    }
    return paidStatuses.contains(status);
  }

  Future<List<String>> _conversationIdsForRental(String rentalId) async {
    try {
      final response = await _supabaseClient
          .from('conversations')
          .select('id')
          .eq('rental_id', rentalId);
      return _asRows(response)
          .map((row) => row['id']?.toString())
          .whereType<String>()
          .toList(growable: false);
    } on PostgrestException catch (error) {
      if (error.code == 'PGRST204') return const [];
      rethrow;
    }
  }

  Future<void> _deleteRentalNotifications(String rentalId) async {
    try {
      await _supabaseClient
          .from('notifications')
          .delete()
          .eq('rental_id', rentalId);
    } on PostgrestException catch (error) {
      if (error.code != 'PGRST204') rethrow;
    }
  }

  List<Map<String, dynamic>> _asRows(dynamic response) {
    return (response as List<dynamic>)
        .whereType<Map>()
        .map((row) => Map<String, dynamic>.from(row))
        .toList();
  }
}

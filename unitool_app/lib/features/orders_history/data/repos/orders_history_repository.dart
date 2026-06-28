// lib/features/orders_history/data/repos/orders_history_repository.dart
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../home/data/models/home_tool_model.dart';
import '../models/order_item_model.dart';

class OrdersHistoryRepository {
  OrdersHistoryRepository({SupabaseClient? supabaseClient})
    : _supabaseClient = supabaseClient ?? Supabase.instance.client;

  final SupabaseClient _supabaseClient;
  static const String _hiddenRentalsPrefix = 'hidden_rental_history_';

  Future<List<OrderItemModel>> fetchUserOrdersHistory() async {
    final user = _supabaseClient.auth.currentUser;
    if (user == null) {
      throw Exception('You must be signed in to view your orders.');
    }

    final rentals = await _fetchRentals(user.id);
    final hiddenRentalIds = await _hiddenRentalIdsFor(user.id);
    final purchases = await _fetchPurchases(user.id);
    final itemIds = <String>{
      ...rentals.map(_itemIdFromRow).whereType<String>(),
      ...purchases.map(_itemIdFromRow).whereType<String>(),
    };
    final itemsById = await _fetchItemsById(itemIds);

    return [
      ...rentals
          .where((rental) {
            final rentalId = rental['id']?.toString();
            return rentalId == null || !hiddenRentalIds.contains(rentalId);
          })
          .map((rental) {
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

  Future<void> hideRentalFromHistory(String rentalId) async {
    final user = _supabaseClient.auth.currentUser;
    if (user == null) {
      throw Exception('You must be signed in to update rental history.');
    }
    if (rentalId.isEmpty) {
      throw Exception('This rental is missing its reference.');
    }

    final prefs = await SharedPreferences.getInstance();
    final key = '$_hiddenRentalsPrefix${user.id}';
    final hiddenIds = prefs.getStringList(key) ?? const <String>[];
    if (hiddenIds.contains(rentalId)) return;
    await prefs.setStringList(key, [...hiddenIds, rentalId]);
  }

  /// Returns the rental and makes the item available again.
  /// Tries the RPC first; falls back to direct DB updates if the RPC
  /// is not yet deployed.
  Future<void> returnRental(String rentalId) async {
    final user = _supabaseClient.auth.currentUser;
    if (user == null) {
      throw Exception('You must be signed in to return this item.');
    }
    if (rentalId.isEmpty) {
      throw Exception('This rental is missing its reference.');
    }

    bool rpcSucceeded = false;

    try {
      final result = await _supabaseClient.rpc(
        'return_rental',
        params: {'p_rental_id': rentalId, 'p_user_id': user.id},
      );

      // The RPC returns a JSON object with a 'success' field.
      if (result is Map) {
        final success = result['success'] as bool? ?? false;
        if (!success) {
          final error = result['error']?.toString() ?? 'Return failed.';
          throw Exception(error);
        }
        rpcSucceeded = true;
      } else {
        // Unexpected return type – fall through to manual update.
        rpcSucceeded = false;
      }
    } on PostgrestException catch (e) {
      // PGRST202 = function does not exist; fall back to manual update.
      if (e.code == 'PGRST202' ||
          e.message.contains('does not exist') ||
          e.message.contains('Could not find the function')) {
        rpcSucceeded = false;
      } else {
        rethrow;
      }
    }

    if (!rpcSucceeded) {
      await _manualReturnRental(rentalId, user.id);
    }
  }

  Future<void> _manualReturnRental(String rentalId, String userId) async {
    // Fetch the rental – accept either borrower_id or renter_id column.
    List<Map<String, dynamic>> rows;
    try {
      final response = await _supabaseClient
          .from('rentals')
          .select()
          .eq('id', rentalId)
          .or('borrower_id.eq.$userId,renter_id.eq.$userId');
      rows = _asRows(response);
    } catch (_) {
      // If the OR filter fails (column missing), try a plain fetch.
      final response = await _supabaseClient
          .from('rentals')
          .select()
          .eq('id', rentalId);
      rows = _asRows(response);
    }

    if (rows.isEmpty) {
      throw Exception(
        'Rental not found or you are not authorised to return it.',
      );
    }

    final rental = rows.first;
    final itemId = rental['item_id']?.toString();

    // Update rental status to returned.
    await _supabaseClient
        .from('rentals')
        .update({
          'status': 'returned',
          'updated_at': DateTime.now().toIso8601String(),
        })
        .eq('id', rentalId);

    // Make item available again.
    if (itemId != null && itemId.isNotEmpty) {
      await _supabaseClient
          .from('items')
          .update({
            'available': true,
            'updated_at': DateTime.now().toIso8601String(),
          })
          .eq('id', itemId);
    }
  }

  Future<List<Map<String, dynamic>>> _fetchRentals(String userId) async {
    // Try borrower_id first; fall back to renter_id if the column doesn't exist.
    try {
      final response = await _supabaseClient
          .from('rentals')
          .select()
          .eq('borrower_id', userId)
          .eq('transaction_type', 'rent')
          .order('created_at', ascending: false);
      return _asRows(response).where(_isPaidRental).toList(growable: false);
    } on PostgrestException catch (e) {
      if (e.code == 'PGRST204' || e.message.contains('borrower_id')) {
        // Column doesn't exist – try renter_id.
        final response = await _supabaseClient
            .from('rentals')
            .select()
            .eq('renter_id', userId)
            .eq('transaction_type', 'rent')
            .order('created_at', ascending: false);
        return _asRows(response).where(_isPaidRental).toList(growable: false);
      }
      rethrow;
    }
  }

  Future<List<Map<String, dynamic>>> _fetchPurchases(String userId) async {
    try {
      final response = await _supabaseClient
          .from('rentals')
          .select()
          .eq('borrower_id', userId)
          .eq('transaction_type', 'sale')
          .order('created_at', ascending: false);
      return _asRows(response).where(_isPaidRental).toList(growable: false);
    } on PostgrestException catch (e) {
      if (e.code == 'PGRST204' || e.message.contains('borrower_id')) {
        final response = await _supabaseClient
            .from('rentals')
            .select()
            .eq('renter_id', userId)
            .eq('transaction_type', 'sale')
            .order('created_at', ascending: false);
        return _asRows(response).where(_isPaidRental).toList(growable: false);
      }
      rethrow;
    }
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
    final paymentStatus = row['payment_status']
        ?.toString()
        .trim()
        .toLowerCase();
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

  Future<Set<String>> _hiddenRentalIdsFor(String userId) async {
    final prefs = await SharedPreferences.getInstance();
    return (prefs.getStringList('$_hiddenRentalsPrefix$userId') ??
            const <String>[])
        .toSet();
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

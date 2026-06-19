import 'package:supabase_flutter/supabase_flutter.dart';

class RentalStatusRepository {
  RentalStatusRepository({SupabaseClient? supabase})
    : _supabase = supabase ?? Supabase.instance.client;

  final SupabaseClient _supabase;

  Future<DateTime?> fetchActiveRentalEndDate(String itemId) async {
    if (itemId.isEmpty) return null;

    await _supabase.rpc('release_expired_rental_items');

    final today = DateTime.now().toIso8601String().split('T').first;
    final response = await _supabase
        .from('rentals')
        .select('end_date, status')
        .eq('item_id', itemId)
        .inFilter('status', ['active', 'confirmed', 'paid'])
        .gte('end_date', today)
        .order('end_date', ascending: false)
        .limit(1)
        .maybeSingle();

    if (response == null) return null;
    return DateTime.tryParse(response['end_date']?.toString() ?? '')?.toLocal();
  }
}

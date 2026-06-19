import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:unitool_app/features/discover/domain/entities/discover_filters.dart';
import 'package:unitool_app/features/home/data/models/home_tool_model.dart';

abstract class DiscoverRemoteDataSource {
  Future<List<ToolModel>> fetchTools({
    required DiscoverFilters filters,
    required int page,
    required int pageSize,
  });
}

class DiscoverRemoteDataSourceImpl implements DiscoverRemoteDataSource {
  DiscoverRemoteDataSourceImpl({required SupabaseClient supabase})
      : _supabase = supabase;

  final SupabaseClient _supabase;

  @override
  Future<List<ToolModel>> fetchTools({
    required DiscoverFilters filters,
    required int page,
    required int pageSize,
  }) async {
    // Release expired rentals first
    try {
      // Maintenance task: ensure expired rentals are cleared. 
      // If this RPC is missing or fails, it shouldn't stop the user from browsing.
      await _supabase.rpc('release_expired_rental_items');
    } catch (e) {
      // Log maintenance failure silently or as a warning
    }

    final start = page * pageSize;
    final end = start + pageSize - 1;

    // Use !inner join for owner profiles. This allows us to filter items 
    // based on owner attributes (like faculty) at the database level.
    var query = _supabase.from('items').select(
          '*, owner:profiles!owner_id!inner(id, full_name, university, faculty, avatar_url)',
        );

    // ====================== Search ======================
    if (filters.searchQuery.trim().isNotEmpty) {
      final escapedSearch = filters.searchQuery.trim().replaceAll(',', ' ');
      query = query.or(
        'title.ilike.%$escapedSearch%,'
        'description.ilike.%$escapedSearch%,'
        'category.ilike.%$escapedSearch%',
      );
    }

    // ====================== Filters ======================
    if (filters.categories.isNotEmpty) {
      query = query.inFilter('category', filters.categories.toList());
    }

    if (filters.conditions.isNotEmpty) {
      query = query.inFilter('condition', filters.conditions.toList());
    }

    if (filters.rentalPeriods.isNotEmpty) {
      query = query.inFilter('rental_period', filters.rentalPeriods.toList());
    }

    if (filters.listingTypes.isNotEmpty) {
      final normalized = filters.listingTypes
          .map((type) => type.toLowerCase())
          .toList(growable: false);
      query = query.inFilter('listing_type', normalized);
    }

    if (filters.faculties.isNotEmpty) {
      query = query.inFilter('owner.faculty', filters.faculties.toList());
    }

    // ====================== Status / Available ======================
    if (filters.statuses.isNotEmpty) {
      final wantsAvailable = filters.statuses.contains('Available');
      final wantsUnavailable = filters.statuses.contains('Unavailable');

      if (wantsAvailable && wantsUnavailable) {
        // Show both
      } else if (wantsAvailable) {
        query = query.eq('available', true);
      } else if (wantsUnavailable) {
        query = query.eq('available', false);
      }
    }
    // لو مفيش فلتر statuses → نجيب الكل (مهم جداً لـ "All Products")

    // ====================== Other Filters ======================
    if (filters.minRentalDuration != null) {
      query = query.gte('rental_duration_min', filters.minRentalDuration!);
    }
    if (filters.maxRentalDuration != null) {
      query = query.lte('rental_duration_max', filters.maxRentalDuration!);
    }
    if (filters.minPrice != null) {
      query = query.gte('price', filters.minPrice!);
    }
    if (filters.maxPrice != null) {
      query = query.lte('price', filters.maxPrice!);
    }

    if (filters.availableNow) {
      final today = DateTime.now().toIso8601String().split('T').first;
      query = query.eq('available', true).lte('availability_date', today);
    }

    // ====================== Final Query ======================
    final response = await query
        .order('created_at', ascending: false)
        .range(start, end);

    return response.map((json) => ToolModel.fromSupabase(json)).toList();
  }
}
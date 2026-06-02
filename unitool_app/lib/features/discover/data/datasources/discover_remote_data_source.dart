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
    final start = page * pageSize;
    final end = start + pageSize - 1;

    var query = _supabase
        .from('items')
        .select(
          '*, owner:profiles!owner_id(id, full_name, university, faculty, avatar_url)',
        );

    if (filters.searchQuery.trim().isNotEmpty) {
      final escapedSearch = filters.searchQuery.trim().replaceAll(',', ' ');
      query = query.or(
        'title.ilike.%$escapedSearch%,description.ilike.%$escapedSearch%,category.ilike.%$escapedSearch%',
      );
    }

    if (filters.category != null) {
      query = query.eq('category', filters.category!);
    }
    if (filters.rentalPeriod != null) {
      query = query.eq('rental_period', filters.rentalPeriod!);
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

    final response = await query
        .order('created_at', ascending: false)
        .range(start, end);

    final tools = response.map((json) => ToolModel.fromSupabase(json)).where((
      tool,
    ) {
      final faculty = filters.faculty;
      if (faculty == null) return true;
      return tool.ownerFaculty.toLowerCase() == faculty.toLowerCase();
    }).toList();

    return tools;
  }
}

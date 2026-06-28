import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:unitool_app/features/home/data/models/home_tool_model.dart';

class MarketplaceEndpoint {
  MarketplaceEndpoint({SupabaseClient? supabase})
    : _supabase = supabase ?? Supabase.instance.client;

  final SupabaseClient _supabase;

  Future<Map<String, dynamic>> getToolsMarketplace({
    String? searchQuery,
    List<String>? categories,
    List<String>? conditions,
    List<String>? listingTypes,
    List<String>? statuses,
    double? minPrice,
    double? maxPrice,
    int page = 0,
    int pageSize = 20,
  }) async {
    try {
      final start = page * pageSize;
      final end = start + pageSize - 1;

      var query = _supabase
          .from('items')
          .select(
            '*, owner:profiles!owner_id!inner(id, full_name, university, faculty, avatar_url)',
          );

      if (searchQuery != null && searchQuery.trim().isNotEmpty) {
        final escapedSearch = searchQuery.trim().replaceAll(',', ' ');
        query = query.or(
          'title.ilike.%$escapedSearch%,'
          'description.ilike.%$escapedSearch%,'
          'category.ilike.%$escapedSearch%',
        );
      }

      if (categories != null && categories.isNotEmpty) {
        query = query.inFilter('category', categories);
      }

      if (conditions != null && conditions.isNotEmpty) {
        query = query.inFilter('condition', conditions);
      }

      if (listingTypes != null && listingTypes.isNotEmpty) {
        final normalized = listingTypes
            .map((type) => type.toLowerCase().trim())
            .toList(growable: false);
        query = query.inFilter('listing_type', normalized);
      }

      if (statuses != null && statuses.isNotEmpty) {
        final wantsAvailable = statuses.contains('Available');
        final wantsUnavailable = statuses.contains('Unavailable');

        if (wantsAvailable && wantsUnavailable) {
          // Show both - no filter
        } else if (wantsAvailable) {
          query = query.eq('available', true);
        } else if (wantsUnavailable) {
          query = query.eq('available', false);
        }
      }

      if (minPrice != null) {
        query = query.gte('price', minPrice);
      }

      if (maxPrice != null) {
        query = query.lte('price', maxPrice);
      }

      final response = await query
          .order('created_at', ascending: false)
          .range(start, end);

      final tools = (response as List)
          .map(
            (json) => ToolModel.fromSupabase(Map<String, dynamic>.from(json)),
          )
          .toList(growable: false);

      final formattedTools = tools
          .map(
            (tool) => {
              'id': tool.id,
              'name': tool.title,
              'category': tool.category,
              'image': tool.imageUrl,
              'price': tool.price,
            },
          )
          .toList(growable: false);

      return {
        'type': 'tools_list',
        'message': 'Marketplace tools fetched successfully',
        'tools': formattedTools,
      };
    } on PostgrestException catch (e) {
      return {
        'type': 'error',
        'message': 'Database error: ${e.message}',
        'tools': <dynamic>[],
      };
    } catch (e) {
      return {
        'type': 'error',
        'message': 'Failed to fetch tools: $e',
        'tools': <dynamic>[],
      };
    }
  }
}

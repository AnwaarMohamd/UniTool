// lib/features/home/data/repos/home_repository.dart
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:unitool_app/features/home/data/models/home_tool_model.dart';

class HomeRepository {
  final SupabaseClient _supabaseClient;

  HomeRepository({SupabaseClient? supabaseClient})
    : _supabaseClient = supabaseClient ?? Supabase.instance.client;

  Future<List<ToolModel>> fetchHomeTools() async {
    try {
      final rentResponse = await _fetchByListingType('rent');
      final saleResponse = await _fetchByListingType('sale');
      final response = [...rentResponse, ...saleResponse];

      return response.map((json) => ToolModel.fromSupabase(json)).toList();
    } catch (e) {
      throw Exception('Failed to fetch tools: $e');
    }
  }

  Future<List<dynamic>> _fetchByListingType(String listingType) async {
    return await _supabaseClient
        .from('items')
        .select(
          '*, owner:profiles!owner_id(id, full_name, university, faculty, avatar_url)',
        )
        .eq('listing_type', listingType)
        .order('created_at', ascending: false)
        .limit(12) as List<dynamic>;
  }

  Future<String> fetchUserFaculty() async {
    try {
      final userId = _supabaseClient.auth.currentUser?.id;
      if (userId == null) return "Engineering";

      final response = await _supabaseClient
          .from('profiles')
          .select('faculty')
          .eq('id', userId)
          .single();

      return response['faculty']?.toString() ?? "Engineering";
    } catch (e) {
      return "Engineering";
    }
  }
}

import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:unitool_app/features/home/data/models/home_tool_model.dart';

class MyToolsRepository {
  MyToolsRepository({SupabaseClient? supabase})
    : _supabase = supabase ?? Supabase.instance.client;

  final SupabaseClient _supabase;

  String? get _userId => _supabase.auth.currentUser?.id;

  Future<List<ToolModel>> fetchMyTools() async {
    final userId = _userId;
    if (userId == null) {
      throw Exception('You must be signed in to view your tools.');
    }

    final response = await _supabase
        .from('items')
        .select(
          '*, owner:profiles!owner_id(id, full_name, university, faculty, avatar_url)',
        )
        .eq('owner_id', userId)
        .order('created_at', ascending: false);

    return (response as List)
        .map((row) => ToolModel.fromSupabase(Map<String, dynamic>.from(row)))
        .toList(growable: false);
  }

  Future<void> updateAvailability({
    required String itemId,
    required bool available,
  }) async {
    final userId = _userId;
    if (userId == null) {
      throw Exception('You must be signed in to update this tool.');
    }

    await _supabase
        .from('items')
        .update({'available': available})
        .eq('id', itemId)
        .eq('owner_id', userId);
  }

  Future<void> deleteTool(String itemId) async {
    final userId = _userId;
    if (userId == null) {
      throw Exception('You must be signed in to delete this tool.');
    }

    await _supabase
        .from('items')
        .delete()
        .eq('id', itemId)
        .eq('owner_id', userId);
  }

  Future<ToolModel> fetchToolById(String itemId) async {
    final userId = _userId;
    if (userId == null) {
      throw Exception('You must be signed in to edit this tool.');
    }

    final response = await _supabase
        .from('items')
        .select(
          '*, owner:profiles!owner_id(id, full_name, university, faculty, avatar_url)',
        )
        .eq('id', itemId)
        .eq('owner_id', userId)
        .maybeSingle();

    if (response == null) {
      throw Exception('Tool not found or you do not have permission.');
    }

    return ToolModel.fromSupabase(Map<String, dynamic>.from(response));
  }
}

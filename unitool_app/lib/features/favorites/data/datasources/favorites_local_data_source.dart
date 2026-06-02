import 'dart:convert';

import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:unitool_app/core/helpers/cache_helper.dart';

abstract class FavoritesLocalDataSource {
  Future<List<String>> getFavoriteIds();

  Future<void> saveFavoriteIds(List<String> favoriteIds);
}

class FavoritesLocalDataSourceImpl implements FavoritesLocalDataSource {
  FavoritesLocalDataSourceImpl({required SupabaseClient supabase})
    : _supabase = supabase;

  final SupabaseClient _supabase;

  String get _cacheKey {
    final userId = _supabase.auth.currentUser?.id ?? 'guest';
    return 'favorite_item_ids_$userId';
  }

  @override
  Future<List<String>> getFavoriteIds() async {
    final rawValue = CacheHelper.getData(key: _cacheKey);
    if (rawValue is! String || rawValue.isEmpty) return <String>[];

    final decoded = jsonDecode(rawValue);
    if (decoded is! List) return <String>[];

    return decoded.map((item) => item.toString()).toSet().toList();
  }

  @override
  Future<void> saveFavoriteIds(List<String> favoriteIds) async {
    final uniqueIds = favoriteIds.toSet().toList();
    await CacheHelper.saveData(key: _cacheKey, value: jsonEncode(uniqueIds));
  }
}

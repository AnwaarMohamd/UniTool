import 'dart:io';

import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:unitool_app/features/discover/domain/entities/discover_filters.dart';
import 'package:unitool_app/features/discover/domain/repositories/discover_repository.dart';
import 'package:unitool_app/features/home/data/models/home_tool_model.dart';

import '../datasources/discover_remote_data_source.dart';

class DiscoverRepositoryImpl implements DiscoverRepository {
  DiscoverRepositoryImpl({required DiscoverRemoteDataSource remoteDataSource})
    : _remoteDataSource = remoteDataSource;

  final DiscoverRemoteDataSource _remoteDataSource;

  @override
  Future<List<ToolModel>> fetchTools({
    required DiscoverFilters filters,
    required int page,
    required int pageSize,
  }) async {
    try {
      return await _remoteDataSource.fetchTools(
        filters: filters,
        page: page,
        pageSize: pageSize,
      );
    } on SocketException {
      throw Exception('Please check your internet connection.');
    } on PostgrestException {
      throw Exception('Failed to load marketplace tools.');
    } catch (_) {
      throw Exception('Failed to load marketplace tools.');
    }
  }
}

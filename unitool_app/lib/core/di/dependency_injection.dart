import 'package:supabase_flutter/supabase_flutter.dart';

import '../../features/add_item/data/datasource/add_item_remote_data_source.dart';
import '../../features/add_item/data/repositories/add_item_repository_impl.dart';
import '../../features/add_item/domain/repositories/add_item_repository.dart';
import '../../features/discover/data/datasources/discover_remote_data_source.dart';
import '../../features/discover/data/repositories/discover_repository_impl.dart';
import '../../features/discover/domain/repositories/discover_repository.dart';
import '../../features/favorites/data/datasources/favorites_local_data_source.dart';
import '../../features/favorites/data/repositories/favorites_repository_impl.dart';
import '../../features/favorites/domain/repositories/favorites_repository.dart';

class DependencyInjection {
  const DependencyInjection._();

  static bool isInitialized = false;

  static late final SupabaseClient supabaseClient;
  static late final AddItemRemoteDataSource addItemRemoteDataSource;
  static late final AddItemRepository addItemRepository;
  static late final FavoritesLocalDataSource favoritesLocalDataSource;
  static late final FavoritesRepository favoritesRepository;
  static late final DiscoverRemoteDataSource discoverRemoteDataSource;
  static late final DiscoverRepository discoverRepository;

  static void init() {
    supabaseClient = Supabase.instance.client;
    addItemRemoteDataSource = AddItemRemoteDataSourceImpl(
      supabase: supabaseClient,
    );
    addItemRepository = AddItemRepositoryImpl(
      remoteDataSource: addItemRemoteDataSource,
      supabase: supabaseClient,
    );
    favoritesLocalDataSource = FavoritesLocalDataSourceImpl(
      supabase: supabaseClient,
    );
    favoritesRepository = FavoritesRepositoryImpl(
      localDataSource: favoritesLocalDataSource,
    );
    discoverRemoteDataSource = DiscoverRemoteDataSourceImpl(
      supabase: supabaseClient,
    );
    discoverRepository = DiscoverRepositoryImpl(
      remoteDataSource: discoverRemoteDataSource,
    );
    isInitialized = true;
  }
}

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:unitool_app/core/constants/app_strings.dart';
import 'package:unitool_app/core/di/dependency_injection.dart';
import 'package:unitool_app/core/helpers/cache_helper.dart';
import 'package:unitool_app/core/theme/app_theme.dart';
import 'package:unitool_app/core/services/navigation_service.dart';
import 'package:unitool_app/features/favorites/domain/repositories/favorites_repository.dart';
import 'package:unitool_app/features/favorites/presentation/cubit/favorites_cubit.dart';
import 'config/routes/app_router.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  /// Cache Helper
  await CacheHelper.init();

  /// Supabase
  await Supabase.initialize(
    url: AppStrings.supabaseUrl,
    anonKey: AppStrings.supabaseKey,
  );
  DependencyInjection.init();

  runApp(const UniToolApp());
}

class UniToolApp extends StatefulWidget {
  const UniToolApp({super.key});

  @override
  State<UniToolApp> createState() => _UniToolAppState();
}

class _UniToolAppState extends State<UniToolApp> {
  late final FavoritesCubit _favoritesCubit;
  StreamSubscription<AuthState>? _authSubscription;

  @override
  void initState() {
    super.initState();
    _favoritesCubit = FavoritesCubit(
      repository: DependencyInjection.isInitialized
          ? DependencyInjection.favoritesRepository
          : _MemoryFavoritesRepository(),
    )..loadFavorites();
    if (DependencyInjection.isInitialized) {
      _authSubscription = Supabase.instance.client.auth.onAuthStateChange
          .listen((_) {
            _favoritesCubit.loadFavorites();
          });
    }
  }

  @override
  void dispose() {
    _authSubscription?.cancel();
    _favoritesCubit.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider.value(
      value: _favoritesCubit,
      child: MaterialApp(
        navigatorKey: NavigationService.navigatorKey,
        title: 'UniTool',
        debugShowCheckedModeBanner: false,

        theme: AppTheme.lightTheme,

        onGenerateRoute: AppRouter.onGenerateRoute,

        initialRoute: '/splash',

        builder: (context, child) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            // AuthService.setupAuthListener();
          });

          return MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: const TextScaler.linear(1.0)),

            child: child!,
          );
        },
      ),
    );
  }
}

class _MemoryFavoritesRepository implements FavoritesRepository {
  final List<String> _favoriteIds = <String>[];

  @override
  Future<List<String>> getFavorites() async {
    return List.unmodifiable(_favoriteIds);
  }

  @override
  Future<bool> isFavorite(String itemId) async {
    return _favoriteIds.contains(itemId);
  }

  @override
  Future<List<String>> toggleFavorite(String itemId) async {
    if (_favoriteIds.contains(itemId)) {
      _favoriteIds.remove(itemId);
    } else {
      _favoriteIds.add(itemId);
    }
    return List.unmodifiable(_favoriteIds);
  }
}

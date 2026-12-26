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

  if (!AppStrings.hasSupabaseConfig) {
    runApp(const _MissingConfigurationApp());
    return;
  }

  /// Supabase
  await Supabase.initialize(
    url: AppStrings.supabaseUrl,
    anonKey: AppStrings.supabaseKey,
  );
  DependencyInjection.init();

  // Suppress the spurious "KeyUpEvent dispatched but key not pressed" assertion
  // that Android fires for the hardware Go Back button (Flutter engine quirk).
  // See: https://github.com/flutter/flutter/issues/142407
  final originalOnError = FlutterError.onError;
  FlutterError.onError = (FlutterErrorDetails details) {
    if (details.exceptionAsString().contains('_pressedKeys.containsKey')) {
      // Ignore — this is an Android back-button key-tracking mismatch in the
      // Flutter engine, not an app bug.
      return;
    }
    originalOnError?.call(details);
  };

  runApp(const UniToolApp());
}

class _MissingConfigurationApp extends StatelessWidget {
  const _MissingConfigurationApp();

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        body: Center(
          child: Padding(
            padding: EdgeInsets.all(24),
            child: Text(
              'Missing Supabase configuration. Run with '
              '--dart-define=SUPABASE_URL=... and '
              '--dart-define=SUPABASE_ANON_KEY=...',
              textAlign: TextAlign.center,
            ),
          ),
        ),
      ),
    );
  }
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

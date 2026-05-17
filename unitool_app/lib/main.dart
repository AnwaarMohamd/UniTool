import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:unitool_app/core/constants/app_strings.dart';
import 'package:unitool_app/core/helpers/cache_helper.dart';
import 'package:unitool_app/core/theme/app_theme.dart';
import 'package:unitool_app/core/services/navigation_service.dart';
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

  runApp(const UniToolApp());
}

class UniToolApp extends StatelessWidget {
  const UniToolApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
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
    );
  }
}

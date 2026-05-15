import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:unitool_app/core/constants/app_strings.dart';
import 'package:unitool_app/core/services/auth_service.dart';
import 'package:unitool_app/core/theme/app_theme.dart';
import 'config/routes/app_router.dart';

void main() async {
  await Supabase.initialize(
    url: AppStrings.supabaseUrl,
    anonKey: AppStrings.supabaseKey,
  );
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const UniToolApp());
}

class UniToolApp extends StatelessWidget {
  const UniToolApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'UniTool',
      debugShowCheckedModeBanner: false,

      // إعدادات الثيم الموحدة للتطبيق
      theme: AppTheme.lightTheme,

      // Router
      onGenerateRoute: AppRouter.onGenerateRoute,

      // البداية من صفحة الـ Login
      initialRoute: '/splash',

      // إضافة لضمان ثبات أحجام الخطوط على كل الموبايلات
      builder: (context, child) {
        // Setup Auth Listener
        WidgetsBinding.instance.addPostFrameCallback((_) {
          AuthService.setupAuthListener(context);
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

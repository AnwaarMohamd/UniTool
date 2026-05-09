import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:unitool_app/core/theme/app_color.dart';
import 'package:unitool_app/core/theme/app_text_styles.dart';
import 'package:unitool_app/core/theme/app_theme.dart';
import 'config/routes/app_router.dart';

void main() {
  //TODO : Initialize any services or dependencies here if needed (Supabase, Firebase, Hive, etc.)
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

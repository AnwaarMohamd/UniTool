import 'package:flutter/material.dart';
import 'package:unitool_app/core/theme/app_color.dart';
import 'package:unitool_app/core/theme/app_text_styles.dart';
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
      theme: ThemeData(
        useMaterial3: true,
        primaryColor: AppColors.primary,
        scaffoldBackgroundColor: AppColors.background,
        colorScheme: ColorScheme.fromSeed(
          seedColor: AppColors.primary,
          secondary: AppColors.secondary,
          surface: Colors.white,
        ),
        // ضبط الخطوط بناءً على اللي عملناه في AppTextStyles
        textTheme: TextTheme(
          displayLarge: AppTextStyles.heading1,
          bodyLarge: AppTextStyles.bodyMedium,
        ),
        // شكل الأزرار الافتراضي
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.primary,
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        ),
      ),

      // Router
      onGenerateRoute: AppRouter.onGenerateRoute,

      // البداية من صفحة الـ Login
      initialRoute: '/onboarding',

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

import 'package:flutter/material.dart';
import 'package:unitool_app/core/theme/app_color.dart';

class AppTheme {
  static ThemeData get lightTheme {
    return ThemeData(
      useMaterial3: true,
      scaffoldBackgroundColor: AppColors.background,
      colorScheme: ColorScheme.fromSeed(
        seedColor: AppColors.primary,
        primary: AppColors.primary,
        secondary: AppColors.secondary,
      ),
      fontFamily: 'Poppins', // Ensure this is in pubspec.yaml
      textTheme: const TextTheme(
        displayLarge: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: AppColors.text),
        bodyLarge: TextStyle(fontSize: 16, color: AppColors.text),
      ),
    );
  }
}
import 'package:flutter/material.dart';
import 'package:unitool_app/core/theme/app_color.dart';

class AppTextStyles {
  static TextStyle get heading1 => const TextStyle(
    fontFamily: 'Poppins',
    fontSize: 28,
    fontWeight: FontWeight.bold,
    color: AppColors.text,
  );

  static TextStyle get heading2 => const TextStyle(
    fontFamily: 'Poppins',
    fontSize: 20,
    fontWeight: FontWeight.w600,
    color: AppColors.text,
  );

  static TextStyle get bodyLarge => const TextStyle(
    fontFamily: 'Inter',
    fontSize: 16,
    color: AppColors.text,
  );

  static TextStyle get bodyMedium => TextStyle(
    fontFamily: 'Inter',
    fontSize: 14,
    color: AppColors.text.withOpacity(0.7),
  );

  static TextStyle get buttonText => const TextStyle(
    fontFamily: 'Poppins',
    fontSize: 16,
    fontWeight: FontWeight.bold,
    color: Colors.white,
  );
}

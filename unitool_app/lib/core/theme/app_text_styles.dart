import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:unitool_app/core/theme/app_color.dart'; // تأكد من إضافته في pubspec.yaml

class AppTextStyles {
  static TextStyle get heading1 => GoogleFonts.poppins(
    fontSize: 28,
    fontWeight: FontWeight.bold,
    color: AppColors.text,
  );

  static TextStyle get heading2 => GoogleFonts.poppins(
    fontSize: 20,
    fontWeight: FontWeight.w600,
    color: AppColors.text,
  );

  static TextStyle get bodyLarge =>
      GoogleFonts.inter(fontSize: 16, color: AppColors.text);

  static TextStyle get bodyMedium =>
      GoogleFonts.inter(fontSize: 14, color: AppColors.text.withOpacity(0.7));

  static TextStyle get buttonText => GoogleFonts.poppins(
    fontSize: 16,
    fontWeight: FontWeight.bold,
    color: Colors.white,
  );
}

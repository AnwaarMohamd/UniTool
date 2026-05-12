import 'package:flutter/material.dart';

class AppSpacing {
  // الأبعاد الأساسية (القيم الرقمية)
  static const double s4 = 4.0;
  static const double s8 = 8.0;
  static const double s12 = 12.0;
  static const double s16 = 16.0;
  static const double s20 = 16.0;

  static const double s24 = 24.0;
  static const double s32 = 32.0;
  static const double s40 = 40.0;
  static const double s80 = 80.0;

  // Vertical Spacing (الارتفاع)
  static const verticalS4 = SizedBox(height: s4);
  static const verticalS8 = SizedBox(height: s8);
  static const verticalS12 = SizedBox(height: s12);
  static const verticalS16 = SizedBox(height: s16);
  
  static const verticalS20 = SizedBox(height: s20);

  static const verticalS24 = SizedBox(height: s24);
  static const verticalS32 = SizedBox(height: s32);
  static const verticalS40 = SizedBox(height: s40);
  static const verticalS80 = SizedBox(height: s80);

  // Horizontal Spacing (العرض)
  static const horizontalS4 = SizedBox(width: s4);
  static const horizontalS8 = SizedBox(width: s8);
  static const horizontalS12 = SizedBox(width: s12);
  static const horizontalS16 = SizedBox(width: s16);
  static const horizontalS24 = SizedBox(width: s24);
}

import 'package:flutter/material.dart';

import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';

class LoginHeader extends StatelessWidget {
  const LoginHeader({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Center(child: Image.asset('assets/images/logo.png', height: 100)),

        AppSpacing.verticalS40,

        Text("Welcome Back", style: AppTextStyles.heading1),

        AppSpacing.verticalS8,

        Text(
          "Sign in to access UniTool marketplace",
          style: AppTextStyles.bodyMedium,
        ),
      ],
    );
  }
}

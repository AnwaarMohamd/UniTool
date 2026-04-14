import 'package:flutter/material.dart';
import 'package:unitool_app/core/theme/app_color.dart';
import 'package:unitool_app/core/widgets/app_text_feild.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/app_button.dart';

class LoginScreen extends StatelessWidget {
  const LoginScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.s24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AppSpacing.verticalS80,
              Center(child: Image.asset('assets/images/logo.png', height: 100)),
              AppSpacing.verticalS40,
              Text("Welcome Back", style: AppTextStyles.heading1),
              AppSpacing.verticalS8,
              Text(
                "Sign in to access UniTool marketplace",
                style: AppTextStyles.bodyMedium,
              ),
              AppSpacing.verticalS32,
              const AppTextField(
                hint: "University Email",
                icon: Icons.email_outlined,
              ),
              AppSpacing.verticalS16,
              const AppTextField(
                hint: "Password",
                icon: Icons.lock_outline,
                isPassword: true,
              ),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: () {},
                  child: const Text(
                    "Forgot Password?",
                    style: TextStyle(color: AppColors.primary),
                  ),
                ),
              ),
              AppSpacing.verticalS24,
              AppButton(
                text: "Sign In",
                onPressed: () =>
                    Navigator.pushReplacementNamed(context, '/home'),
              ),
              AppSpacing.verticalS40,
              Center(
                child: GestureDetector(
                  onTap: () => Navigator.pushNamed(context, '/register'),
                  child: RichText(
                    text: TextSpan(
                      text: "Don't have an account? ",
                      style: AppTextStyles.bodyMedium,
                      children: const [
                        TextSpan(
                          text: "Sign Up",
                          style: TextStyle(
                            color: AppColors.primary,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

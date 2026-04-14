import 'package:flutter/material.dart';
import 'package:unitool_app/core/theme/app_color.dart';
import 'package:unitool_app/core/widgets/app_text_feild.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/app_button.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  int _currentStep = 0;
  bool _agreeToTerms = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text("Create Account", style: AppTextStyles.heading2),
      ),
      body: Theme(
        data: Theme.of(context).copyWith(
          colorScheme: const ColorScheme.light(primary: AppColors.primary),
        ),
        child: Stepper(
          type: StepperType.horizontal,
          currentStep: _currentStep,
          onStepContinue: () {
            if (_currentStep < 2) setState(() => _currentStep += 1);
          },
          onStepCancel: () {
            if (_currentStep > 0) setState(() => _currentStep -= 1);
          },
          steps: [
            Step(
              isActive: _currentStep >= 0,
              title: const Text("Basic"),
              content: Column(
                children: [
                  const AppTextField(
                    hint: "Full Name",
                    icon: Icons.person_outline,
                  ),
                  AppSpacing.verticalS16,
                  const AppTextField(
                    hint: "Phone Number",
                    icon: Icons.phone_android,
                  ),
                ],
              ),
            ),
            Step(
              isActive: _currentStep >= 1,
              title: const Text("Uni"),
              content: Column(
                children: [
                  const AppTextField(
                    hint: "University Email",
                    icon: Icons.school_outlined,
                  ),
                  AppSpacing.verticalS16,
                  const AppTextField(
                    hint: "Student ID Number",
                    icon: Icons.badge_outlined,
                  ),
                ],
              ),
            ),
            Step(
              isActive: _currentStep >= 2,
              title: const Text("Verify"),
              content: Column(
                children: [
                  const AppTextField(
                    hint: "Password",
                    icon: Icons.lock_outline,
                    isPassword: true,
                  ),
                  AppSpacing.verticalS16,
                  CheckboxListTile(
                    value: _agreeToTerms,
                    onChanged: (val) => setState(() => _agreeToTerms = val!),
                    title: Wrap(
                      children: [
                        const Text("I agree to the "),
                        GestureDetector(
                          onTap: () => Navigator.pushNamed(context, '/terms'),
                          child: const Text(
                            "Terms",
                            style: TextStyle(
                              color: AppColors.primary,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        const Text(" and "),
                        GestureDetector(
                          onTap: () => Navigator.pushNamed(context, '/privacy'),
                          child: const Text(
                            "Privacy Policy",
                            style: TextStyle(
                              color: AppColors.primary,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),
                    controlAffinity: ListTileControlAffinity.leading,
                  ),
                  AppSpacing.verticalS24,
                  AppButton(
                    text: "Finish & Register",
                    onPressed: _agreeToTerms
                        ? () => Navigator.pushNamed(context, '/home')
                        : () {},
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

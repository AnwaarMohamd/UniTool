import 'package:flutter/material.dart';
import 'package:unitool_app/core/theme/app_color.dart';
import 'package:unitool_app/core/theme/app_spacing.dart';
import 'package:unitool_app/core/widgets/app_button.dart';

import 'widgets/basic_step.dart';
import 'widgets/university_step.dart';
import 'widgets/security_step.dart';

class SignupScreen extends StatefulWidget {
  const SignupScreen({super.key});

  @override
  State<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends State<SignupScreen> {
  int currentStep = 0;

  final basicKey = GlobalKey<SignupBasicStepState>();
  final uniKey = GlobalKey<SignupUniversityStepState>();
  final securityKey = GlobalKey<SignupSecurityStepState>();

  void nextStep() {
    bool isValid = false;

    if (currentStep == 0) {
      isValid = basicKey.currentState!.validate();
    } else if (currentStep == 1) {
      isValid = uniKey.currentState!.validate();
    } else if (currentStep == 2) {
      isValid = securityKey.currentState!.validate();
    }

    if (!isValid) return;

    if (currentStep < 2) {
      setState(() => currentStep++);
    } else {
      Navigator.pushReplacementNamed(context, '/home');
    }
  }

  void backStep() {
    if (currentStep > 0) {
      setState(() => currentStep--);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Create Account")),
      body: Column(
        children: [
          Expanded(
            child: Stepper(
              type: StepperType.horizontal,
              currentStep: currentStep,
              onStepContinue: nextStep,
              onStepCancel: backStep,
              controlsBuilder: (context, _) {
                return const SizedBox.shrink();
              },
              steps: [
                Step(
                  title: const Text("Basic"),
                  isActive: currentStep >= 0,
                  content: SignupBasicStep(key: basicKey),
                ),
                Step(
                  title: const Text("University"),
                  isActive: currentStep >= 1,
                  content: SignupUniversityStep(key: uniKey),
                ),
                Step(
                  title: const Text("Security"),
                  isActive: currentStep >= 2,
                  content: SignupSecurityStep(key: securityKey),
                ),
              ],
            ),
          ),

          Padding(
            padding: const EdgeInsets.all(AppSpacing.s24),
            child: AppButton(
              text: currentStep == 2 ? "Finish & Register" : "Next",
              onPressed: nextStep,
            ),
          ),
        ],
      ),
    );
  }
}
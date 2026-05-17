import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unitool_app/core/helpers/error_dialog.dart';
import 'package:unitool_app/core/helpers/verfication_dialog.dart';
import 'package:unitool_app/core/theme/app_spacing.dart';
import 'package:unitool_app/core/widgets/app_button.dart';
import 'package:unitool_app/features/signup/logic/signup_cubit.dart';
import 'package:unitool_app/features/signup/ui/widgets/basic_step.dart';
import 'package:unitool_app/features/signup/ui/widgets/security_step.dart';
import 'package:unitool_app/features/signup/ui/widgets/step_indicator.dart';
import 'package:unitool_app/features/signup/ui/widgets/university_step.dart';

class SignupScreen extends StatelessWidget {
  const SignupScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => SignupCubit(),
      child: const _SignupView(),
    );
  }
}

class _SignupView extends StatefulWidget {
  const _SignupView();

  @override
  State<_SignupView> createState() => _SignupViewState();
}

class _SignupViewState extends State<_SignupView> {
  @override
  void initState() {
    super.initState();

    context.read<SignupCubit>().checkGoogleUser();
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<SignupCubit>().state;
    final cubit = context.read<SignupCubit>();

    // Handle Error
    if (state.errorMessage != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        showErrorDialog(
          context,
          title: "Sign Up Failed",
          message: state.errorMessage!,
          onPressed: () => cubit.emit(state.copyWith(errorMessage: null)),
        );
      });
    }

    // Handle Success
    if (state.success) {
      WidgetsBinding.instance.addPostFrameCallback((_) async {
        await showVerificationDialog(
          context,

          title: "Verify Your Email",

          message:
              "We've sent a verification link to your university email.\n\nPlease verify your account before logging in to UniTool.",

          buttonText: "Continue",

          onPressed: () {
            Navigator.pushNamedAndRemoveUntil(
              context,

              '/login',

              (route) => false,
            );
          },
        );
      });
    }
    return Scaffold(
      appBar: AppBar(title: const Text("Create Account")),

      body: Column(
        children: [
          /// Progress Indicator
          StepProgress(current: state.step),

          Expanded(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 300),
              child: _buildStep(state.step),
            ),
          ),

          Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              children: [
                /// Main Button (Next / Finish)
                AppButton(
                  text: state.step == 2 ? "Finish" : "Next",
                  isLoading: state.loading,
                  onPressed: () async {
                    if (state.step == 2) {
                      await cubit.submit();
                    } else {
                      cubit.nextStep();
                    }
                  },
                ),

                const SizedBox(height: 12),

                /// Back Button
                if (state.step > 0)
                  TextButton(
                    onPressed: cubit.backStep,
                    child: const Text("Back"),
                  ),

                AppSpacing.verticalS16,

                /// Google Button (يظهر فقط في الخطوة الأولى)
                if (state.step == 0)
                  AppButton(
                    text: "Continue with Google",
                    isLoading: state.loading,
                    onPressed: () async {
                      await cubit.signUpWithGoogle();

                      if (context.mounted) {
                        Navigator.pushReplacementNamed(context, '/authGate');
                      }
                    }, // يمكنك تعديل الـ style ليكون أزرق أو مع أيقونة Google
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStep(int step) {
    switch (step) {
      case 0:
        return const BasicStep();
      case 1:
        return const UniversityStep();
      case 2:
        return const SecurityStep();
      default:
        return const SizedBox();
    }
  }
}

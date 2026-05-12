import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unitool_app/core/helpers/success_dialog.dart';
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

class _SignupView extends StatelessWidget {
  const _SignupView();

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<SignupCubit>();
    final state = context.watch<SignupCubit>().state;

    return Scaffold(
      appBar: AppBar(title: const Text("Create Account")),

      body: Column(
        children: [
          /// 🔥 PROGRESS INDICATOR (custom not Stepper ugly)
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
                AppButton(
                  text: state.step == 2 ? "Finish" : "Next",
                  isLoading: state.loading,
                  onPressed: () async {
                    if (state.step == 2) {
                      await showSuccessDialog(
                        context,
                        title: "Account Created",
                        message:
                            "Your UniTool account has been created successfully.",
                      );

                      Navigator.pushReplacementNamed(context, '/login');
                    } else {
                      cubit.nextStep();
                    }
                  },
                ),

                const SizedBox(height: 10),

                if (state.step > 0)
                  TextButton(
                    onPressed: cubit.backStep,
                    child: const Text("Back"),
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

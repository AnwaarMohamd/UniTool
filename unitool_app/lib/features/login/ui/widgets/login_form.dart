import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/theme/app_color.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_text_feild.dart';

import '../../logic/cubit/login_cubit.dart';

class LoginForm extends StatelessWidget {
  const LoginForm({super.key});

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<LoginCubit>();

    return Column(
      children: [
        AppTextField(
          controller: cubit.emailController,
          hint: "University Email",
          icon: Icons.email_outlined,
        ),

        AppSpacing.verticalS16,

        AppTextField(
          controller: cubit.passwordController,
          hint: "Password",
          icon: Icons.lock_outline,
          isPassword: true,
        ),

        Align(
          alignment: Alignment.centerRight,

          child: TextButton(
            onPressed: () {
              
            },

            child: const Text(
              "Forgot Password?",
              style: TextStyle(color: AppColors.primary),
            ),
          ),
        ),
      ],
    );
  }
}

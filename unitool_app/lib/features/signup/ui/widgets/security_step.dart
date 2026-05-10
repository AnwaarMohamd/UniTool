import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unitool_app/core/helpers/app_regex.dart';
import 'package:unitool_app/core/widgets/app_text_feild.dart';
import 'package:unitool_app/features/signup/logic/signup_cubit.dart';

class SecurityStep extends StatefulWidget {
  const SecurityStep({super.key});

  @override
  State<SecurityStep> createState() => _SecurityStepState();
}

class _SecurityStepState extends State<SecurityStep> {
  bool showPassword = false;
  bool showConfirm = false;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<SignupCubit>();
    final state = context.watch<SignupCubit>().state;

    final password = state.password;
    final confirm = state.confirmPassword;

    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          /// 🔐 PASSWORD FIELD + EYE
          AppTextField(
            icon: Icons.lock,

            hint: "Password",
            isPassword: !showPassword,
            onChanged: cubit.updatePassword,
            suffixIcon: IconButton(
              icon: Icon(
                showPassword ? Icons.visibility_off : Icons.visibility,
              ),
              onPressed: () {
                setState(() => showPassword = !showPassword);
              },
            ),
          ),

          const SizedBox(height: 12),

          /// 🔥 PASSWORD RULES LIVE VALIDATION
          _PasswordRules(password: password),

          const SizedBox(height: 24),

          /// 🔐 CONFIRM PASSWORD + EYE
          AppTextField(
            icon: Icons.lock,
            hint: "Confirm Password",
            isPassword: !showConfirm,
            onChanged: cubit.updateConfirm,
            suffixIcon: IconButton(
              icon: Icon(showConfirm ? Icons.visibility_off : Icons.visibility),
              onPressed: () {
                setState(() => showConfirm = !showConfirm);
              },
            ),
          ),

          const SizedBox(height: 8),

          /// ⚠️ MATCH VALIDATION
          if (confirm.isNotEmpty && confirm != password)
            const Text(
              "Passwords do not match",
              style: TextStyle(color: Colors.red, fontSize: 12),
            ),
        ],
      ),
    );
  }
}

class _PasswordRules extends StatelessWidget {
  final String password;

  const _PasswordRules({required this.password});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _rule("At least 8 characters", AppRegex.hasMinLength(password)),
        _rule("One uppercase letter", AppRegex.hasUpperCase(password)),
        _rule("One lowercase letter", AppRegex.hasLowerCase(password)),
        _rule("One number", AppRegex.hasNumber(password)),
        _rule("One special character", AppRegex.hasSpecialCharacter(password)),
      ],
    );
  }

  Widget _rule(String text, bool done) {
    return AnimatedOpacity(
      duration: const Duration(milliseconds: 200),
      opacity: done ? 0.3 : 1,
      child: Padding(
        padding: const EdgeInsets.only(bottom: 4),
        child: Row(
          children: [
            Icon(
              done ? Icons.check : Icons.circle_outlined,
              size: 14,
              color: done ? Colors.green : Colors.grey,
            ),
            const SizedBox(width: 8),
            Text(
              text,
              style: TextStyle(
                fontSize: 12,
                color: done ? Colors.green : Colors.grey,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

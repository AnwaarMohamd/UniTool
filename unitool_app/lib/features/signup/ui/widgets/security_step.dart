import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unitool_app/core/helpers/app_regex.dart';
import 'package:unitool_app/core/theme/app_color.dart';
import 'package:unitool_app/core/theme/app_spacing.dart';
import 'package:unitool_app/core/theme/app_text_styles.dart';
import 'package:unitool_app/core/widgets/app_text_feild.dart';
import 'package:unitool_app/features/signup/logic/signup_cubit.dart';
import 'package:unitool_app/features/signup/ui/widgets/terms_agreement_widget.dart';

class SecurityStep extends StatefulWidget {
  const SecurityStep({super.key});

  @override
  State<SecurityStep> createState() => _SecurityStepState();
}

class _SecurityStepState extends State<SecurityStep> {

  final securityFormKey = GlobalKey<FormState>();

  @override
  Widget build(BuildContext context) {

    final cubit = context.read<SignupCubit>();

    final state = context.watch<SignupCubit>().state;

    final password = state.password;
    final confirm = state.confirmPassword;

    final isMatched =
        confirm.isNotEmpty && password == confirm;

    return Padding(
      padding: const EdgeInsets.all(24),

      child: Form(
        key: securityFormKey,

        autovalidateMode:
            AutovalidateMode.onUserInteraction,

        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment:
                CrossAxisAlignment.start,

            children: [
              AppSpacing.verticalS12,

              /// TITLE
              Text(
                "Secure Your Account",
                style: AppTextStyles.heading1.copyWith(
                  color: AppColors.secondary,
                  fontSize: 30,
                ),
              ),

              AppSpacing.verticalS4,

              /// SUBTITLE
              Text(
                "Create a strong password to keep your UniTool account safe.",
                style: AppTextStyles.bodyMedium.copyWith(height: 1.6),
              ),

              AppSpacing.verticalS32,

              /// PASSWORD TITLE
              Text(
                "Password",
                style: AppTextStyles.bodyLarge.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),

              AppSpacing.verticalS12,

              /// PASSWORD FIELD
              AppTextField(
                hint: "Enter your password",
                icon: Icons.lock_rounded,
                fieldType: FieldType.password,
                isPassword: true,
                onChanged: cubit.updatePassword,
              ),

              AppSpacing.verticalS20,

              /// PASSWORD RULES
              _PasswordRules(password: password),

              AppSpacing.verticalS32,

              /// CONFIRM TITLE
              Text(
                "Confirm Password",
                style: AppTextStyles.bodyLarge.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),

              AppSpacing.verticalS12,

              /// CONFIRM FIELD
              AppTextField(
                hint: "Re-enter your password",
                icon: Icons.lock_outline_rounded,
                isPassword: true,
                onChanged: cubit.updateConfirm,
              ),

              AppSpacing.verticalS16,

              /// MATCH STATUS
              AnimatedContainer(
                duration: const Duration(milliseconds: 250),

                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),

                decoration: BoxDecoration(
                  color: confirm.isEmpty
                      ? AppColors.background
                      : isMatched
                      ? AppColors.success.withOpacity(0.12)
                      : AppColors.error.withOpacity(0.12),

                  borderRadius: BorderRadius.circular(14),

                  border: Border.all(
                    color: confirm.isEmpty
                        ? AppColors.border
                        : isMatched
                        ? AppColors.success
                        : AppColors.error,
                  ),
                ),

                child: Row(
                  children: [
                    Icon(
                      confirm.isEmpty
                          ? Icons.info_outline
                          : isMatched
                          ? Icons.check_circle
                          : Icons.cancel,

                      color: confirm.isEmpty
                          ? AppColors.grey
                          : isMatched
                          ? AppColors.success
                          : AppColors.error,
                    ),

                    const SizedBox(width: 10),

                    Expanded(
                      child: Text(
                        confirm.isEmpty
                            ? "Please confirm your password"
                            : isMatched
                            ? "Passwords match"
                            : "Passwords do not match",

                        style: AppTextStyles.bodyMedium.copyWith(
                          color: confirm.isEmpty
                              ? AppColors.grey
                              : isMatched
                              ? AppColors.success
                              : AppColors.error,

                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              AppSpacing.verticalS24,

              TermsAgreementWidget(
                value: state.agreeToTerms,
                onChanged: cubit.updateTermsAgreement,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PasswordRules extends StatelessWidget {
  const _PasswordRules({required this.password});

  final String password;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),

      decoration: BoxDecoration(
        color: AppColors.white,

        borderRadius: BorderRadius.circular(20),

        border: Border.all(color: AppColors.border),
      ),

      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,

        children: [
          Text(
            "Password Requirements",
            style: AppTextStyles.bodyLarge.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),

          AppSpacing.verticalS16,

          _rule("At least 8 characters", AppRegex.hasMinLength(password)),

          _rule("One uppercase letter", AppRegex.hasUpperCase(password)),

          _rule("One lowercase letter", AppRegex.hasLowerCase(password)),

          _rule("One number", AppRegex.hasNumber(password)),

          _rule(
            "One special character",
            AppRegex.hasSpecialCharacter(password),
          ),
        ],
      ),
    );
  }

  Widget _rule(String text, bool done) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),

      margin: const EdgeInsets.only(bottom: 12),

      child: Row(
        children: [
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 250),

            child: Icon(
              done
                  ? Icons.check_circle_rounded
                  : Icons.radio_button_unchecked_rounded,

              key: ValueKey(done),

              size: 20,

              color: done ? AppColors.success : AppColors.grey,
            ),
          ),

          const SizedBox(width: 12),

          Text(
            text,

            style: AppTextStyles.bodyMedium.copyWith(
              color: done ? AppColors.success : AppColors.grey,

              fontWeight: done ? FontWeight.w600 : FontWeight.w400,
            ),
          ),
        ],
      ),
    );
  }
}

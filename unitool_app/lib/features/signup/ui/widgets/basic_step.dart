import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unitool_app/core/theme/app_color.dart';
import 'package:unitool_app/core/theme/app_spacing.dart';
import 'package:unitool_app/core/theme/app_text_styles.dart';
import 'package:unitool_app/core/widgets/app_text_feild.dart';
import 'package:unitool_app/features/signup/logic/signup_cubit.dart';

class BasicStep extends StatefulWidget {
  const BasicStep({super.key});

  @override
  State<BasicStep> createState() => _BasicStepState();
}

class _BasicStepState extends State<BasicStep> {
  @override
  Widget build(BuildContext context) {
    final cubit = context.read<SignupCubit>();
 
    final basicFormKey = GlobalKey<FormState>();

    return Padding(
      padding: const EdgeInsets.all(24),

      child: Form(
        key: basicFormKey,
        autovalidateMode: AutovalidateMode.onUserInteraction,

        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.start,

            children: [

              /// TITLE
              Text(
                "Let's Get Started",
                style: AppTextStyles.heading1.copyWith(
                  color: AppColors.secondary,
                  fontSize: 30,
                ),
              ),

              AppSpacing.verticalS12,

              /// SUBTITLE
              Text(
                "Create your UniTool account and start your university journey with smarter tools.",
                style: AppTextStyles.bodyMedium.copyWith(height: 1.6),
              ),

              AppSpacing.verticalS32,

              /// FULL NAME
              Text(
                "Full Name",
                style: AppTextStyles.bodyLarge.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),

              AppSpacing.verticalS12,

              AppTextField(
                hint: "Enter your full name",
                icon: Icons.person_rounded,
                fieldType: FieldType.name,
                onChanged: cubit.updateName,
              ),

              AppSpacing.verticalS24,

              /// EMAIL
              Text(
                "University Email",
                style: AppTextStyles.bodyLarge.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),

              AppSpacing.verticalS12,

              AppTextField(
                hint: "Enter your university email",
                icon: Icons.email_rounded,
                fieldType: FieldType.email,
                keyboardType: TextInputType.emailAddress,
                onChanged: cubit.updateEmail,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

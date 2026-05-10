import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unitool_app/core/widgets/app_text_feild.dart';
import 'package:unitool_app/features/signup/logic/signup_cubit.dart';

class BasicStep extends StatelessWidget {
  const BasicStep({super.key});

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<SignupCubit>();

    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          AppTextField(
            hint: "Full Name",
            icon: Icons.person,
            onChanged: cubit.updateName,
          ),

          const SizedBox(height: 16),

          AppTextField(
            hint: "University Email",
            icon: Icons.email,
            onChanged: cubit.updateEmail,
          ),
        ],
      ),
    );
  }
}

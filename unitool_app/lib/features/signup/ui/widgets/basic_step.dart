import 'package:flutter/material.dart';
import 'package:unitool_app/core/widgets/app_text_feild.dart';

class SignupBasicStep extends StatefulWidget {
  const SignupBasicStep({super.key});

  @override
  State<SignupBasicStep> createState() => SignupBasicStepState();
}

class SignupBasicStepState extends State<SignupBasicStep> {
  final name = TextEditingController();
  final email = TextEditingController();

  bool validate() {
    return name.text.isNotEmpty && email.text.contains("@");
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        AppTextField(
          hint: "Full Name",
          icon: Icons.person,
          controller: name,
        ),
        const SizedBox(height: 16),
        AppTextField(
          hint: "University Email",
          icon: Icons.email,
          controller: email,
        ),
      ],
    );
  }
}
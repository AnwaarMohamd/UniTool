import 'package:flutter/material.dart';
import 'package:unitool_app/core/widgets/app_text_feild.dart';

class SignupSecurityStep extends StatefulWidget {
  const SignupSecurityStep({super.key});

  @override
  State<SignupSecurityStep> createState() => SignupSecurityStepState();
}

class SignupSecurityStepState extends State<SignupSecurityStep> {
  final pass = TextEditingController();
  final confirm = TextEditingController();

  bool agree = false;

  bool validate() {
    return pass.text.length >= 6 &&
        pass.text == confirm.text &&
        agree;
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        AppTextField(
          hint: "Password",
          isPassword: true,
          controller: pass,
          icon: Icons.lock,
        ),

        const SizedBox(height: 16),

        AppTextField(
          hint: "Confirm Password",
          isPassword: true,
          controller: confirm,
          icon: Icons.lock,
        ),

        CheckboxListTile(
          value: agree,
          onChanged: (v) => setState(() => agree = v!),
          title: const Text("I agree to Terms and Privacy Policy"),
          controlAffinity: ListTileControlAffinity.leading,
        ),
      ],
    );
  }
}
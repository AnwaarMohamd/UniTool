import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../logic/cubit/login_cubit.dart';

class GoogleButton extends StatelessWidget {
  const GoogleButton({super.key});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: OutlinedButton.icon(
        onPressed: () {
          context.read<LoginCubit>().loginWithGoogle();
        },
        icon: Image.asset('assets/images/google.png', height: 22),
        label: const Text("Continue with Google"),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unitool_app/features/login/data/repo/login_repo.dart';
import 'package:unitool_app/features/login/logic/cubit/login_cubit.dart';
import 'package:unitool_app/features/login/logic/cubit/login_state.dart';
import 'package:unitool_app/features/login/ui/widgets/google_button.dart';
import 'package:unitool_app/features/login/ui/widgets/login_footer.dart';
import 'package:unitool_app/features/login/ui/widgets/login_form.dart';
import 'package:unitool_app/features/login/ui/widgets/login_header.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_button.dart';

class LoginScreen extends StatelessWidget {
  const LoginScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => LoginCubit(LoginRepo()),

      child: BlocConsumer<LoginCubit, LoginState>(
        listener: (context, state) {
          if (state is LoginSuccess) {
            Navigator.pushReplacementNamed(context, '/authGate');
          }

          if (state is LoginError) {
            ScaffoldMessenger.of(
              context,
            ).showSnackBar(SnackBar(content: Text(state.message)));
          }
        },

        builder: (context, state) {
          final cubit = context.read<LoginCubit>();

          return Scaffold(
            body: SingleChildScrollView(
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.s24),

                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,

                  children: [
                    AppSpacing.verticalS80,

                    const LoginHeader(),

                    AppSpacing.verticalS32,

                    const LoginForm(),

                    AppSpacing.verticalS24,

                    AppButton(
                      text: state is LoginLoading ? "Loading..." : "Sign In",

                      onPressed: () {
                        cubit.login();
                      },
                    ),

                    AppSpacing.verticalS16,

                    const GoogleButton(),

                    AppSpacing.verticalS40,

                    const LoginFooter(),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

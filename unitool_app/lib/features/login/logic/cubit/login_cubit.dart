import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unitool_app/features/login/data/repo/login_repo.dart';
import 'login_state.dart';

class LoginCubit extends Cubit<LoginState> {
  LoginCubit(this.repo) : super(LoginInitial());

  final LoginRepo repo;

  final formKey = GlobalKey<FormState>();
  final emailController = TextEditingController();
  final passwordController = TextEditingController();

  Future<void> login() async {
    if (!(formKey.currentState?.validate() ?? false)) return;
    if (isClosed) return;
    emit(LoginLoading());

    try {
      await repo.login(
        email: emailController.text.trim(),
        password: passwordController.text.trim(),
      );

      if (isClosed) return;
      emit(LoginSuccess());
    } catch (e) {
      if (isClosed) return;
      emit(LoginError(e.toString()));
    }
  }

  Future<void> loginWithGoogle() async {
    try {
      await repo.signInWithGoogle();
    } catch (e) {
      if (isClosed) return;
      emit(LoginError(e.toString()));
    }
  }

  @override
  Future<void> close() {
    emailController.dispose();
    passwordController.dispose();

    return super.close();
  }
}

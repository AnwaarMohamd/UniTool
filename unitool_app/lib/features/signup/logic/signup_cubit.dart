import 'package:bloc/bloc.dart';

import 'signup_state.dart';

class SignupCubit extends Cubit<SignupState> {
  SignupCubit() : super(const SignupState());
  // bool _isPickingImage = false;
  void nextStep() {
    if (!validateStep()) return;

    if (state.step < 2) {
      emit(state.copyWith(step: state.step + 1));
    } else {
      submit();
    }
  }

  void backStep() {
    if (state.step > 0) {
      emit(state.copyWith(step: state.step - 1));
    }
  }

  void updateName(String v) => emit(state.copyWith(name: v));
  void updateEmail(String v) => emit(state.copyWith(email: v));

  void updateUniversity(String v) =>
      emit(state.copyWith(university: v, faculty: null));

  void updateFaculty(String v) => emit(state.copyWith(faculty: v));

  void updateImage(String path) => emit(state.copyWith(idImagePath: path));

  void updatePassword(String v) => emit(state.copyWith(password: v));

  void updateConfirm(String v) => emit(state.copyWith(confirmPassword: v));

  void updateTermsAgreement(bool? value) {
    emit(state.copyWith(agreeToTerms: value ?? false));
  }

  bool validateStep() {
    switch (state.step) {
      case 0:
        return state.name.isNotEmpty && state.email.contains("@");

      case 1:
        return state.university != null &&
            state.faculty != null &&
            state.idImagePath != null;

      case 2:
        return state.password.length >= 6 &&
            state.password == state.confirmPassword &&
            state.agreeToTerms;
      default:
        return false;
    }
  }

  Future<void> submit() async {
    emit(state.copyWith(loading: true));

    try {
      /// 🔥 هنا هتيجي Supabase
      /// 1. create auth user
      /// 2. upload image
      /// 3. save profile table

      await Future.delayed(const Duration(seconds: 2));
    } finally {
      emit(state.copyWith(loading: false));
    }
  }
}

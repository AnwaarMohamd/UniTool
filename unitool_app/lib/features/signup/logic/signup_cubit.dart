import 'package:bloc/bloc.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:unitool_app/features/signup/data/repos/signup_repository.dart';
import 'signup_state.dart';

class SignupCubit extends Cubit<SignupState> {
  final SignupRepository _repository = SignupRepository();

  SignupCubit() : super(const SignupState());

  // ==================== Navigation ====================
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

  // ==================== Update Methods ====================
  void updateName(String v) => emit(state.copyWith(name: v));
  void updateEmail(String v) => emit(state.copyWith(email: v));
  void updateUniversity(String v) =>
      emit(state.copyWith(university: v, faculty: null));
  void updateFaculty(String v) => emit(state.copyWith(faculty: v));
  void updateImage(String path) => emit(state.copyWith(idImagePath: path));
  void updatePassword(String v) => emit(state.copyWith(password: v));
  void updateConfirm(String v) => emit(state.copyWith(confirmPassword: v));
  void updateTermsAgreement(bool? value) =>
      emit(state.copyWith(agreeToTerms: value ?? false));

  // ==================== Google Sign Up ====================
  Future<void> signUpWithGoogle() async {
    emit(state.copyWith(loading: true, errorMessage: null));

    try {
      await _repository.signInWithGoogle();
      final user = Supabase.instance.client.auth.currentUser;
      if (user != null) {
        emit(
          state.copyWith(
            step: 1,
            name:
                user.userMetadata?['full_name'] ??
                user.userMetadata?['name'] ??
                '',
            email: user.email ?? '',
            isGoogleUser: true,
          ),
        );
      }
    } catch (e) {
      emit(
        state.copyWith(errorMessage: "Google Sign In failed: ${e.toString()}"),
      );
    } finally {
      emit(state.copyWith(loading: false));
    }
  }

  // ==================== Validation ====================
  bool validateStep() {
    switch (state.step) {
      case 0:
        return state.name.trim().isNotEmpty &&
            state.email.contains('@') &&
            state.email.contains('.');
      case 1:
        return state.university != null &&
            state.faculty != null &&
            state.idImagePath != null;
      case 2:
        return state.password.length >= 8 &&
            state.password == state.confirmPassword &&
            state.agreeToTerms;
      default:
        return false;
    }
  }

  // ==================== Final Submit ====================
  // داخل submit()
  Future<void> submit() async {
    emit(state.copyWith(loading: true, errorMessage: null));

    try {
      final currentUser = Supabase.instance.client.auth.currentUser;
      if (currentUser == null) throw Exception("No authenticated user");

      String? imageUrl;
      if (state.idImagePath != null) {
        imageUrl = await _repository.uploadStudentId(
          state.idImagePath!,
          currentUser.id,
        );
      }

      await _repository.saveUserProfile(
        userId: currentUser.id,
        fullName: state.name,
        email: state.email,
        university: state.university!,
        faculty: state.faculty!,
        studentIdUrl: imageUrl ?? '',
      );

      emit(state.copyWith(success: true));
    } catch (e) {
      emit(state.copyWith(errorMessage: e.toString()));
    } finally {
      emit(state.copyWith(loading: false));
    }
  }
}

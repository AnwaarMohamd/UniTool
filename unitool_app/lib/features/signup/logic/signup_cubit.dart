import 'package:bloc/bloc.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:unitool_app/features/signup/data/repos/signup_repository.dart';
import 'signup_state.dart';

class SignupCubit extends Cubit<SignupState> {
  final SignupRepository _repository = SignupRepository();

  SignupCubit() : super(const SignupState());

  // ==================== Navigation ====================
  void nextStep() {
    if (isClosed) return;
    if (!validateStep()) return;
    if (state.step < 2) {
      emit(state.copyWith(step: state.step + 1));
    } else {
      submit();
    }
  }

  void backStep() {
    if (isClosed) return;
    if (state.step > 0) {
      emit(state.copyWith(step: state.step - 1));
    }
  }

  // ==================== Update Methods ====================
  void updateName(String v) {
    if (isClosed) return;
    emit(state.copyWith(name: v));
  }

  void updateEmail(String v) {
    if (isClosed) return;
    emit(state.copyWith(email: v));
  }

  void updateUniversity(String v) {
    if (isClosed) return;
    emit(state.copyWith(university: v, faculty: null));
  }

  void updateFaculty(String v) {
    if (isClosed) return;
    emit(state.copyWith(faculty: v));
  }

  void updateImage(String path) {
    if (isClosed) return;
    emit(state.copyWith(idImagePath: path));
  }

  void updatePassword(String v) {
    if (isClosed) return;
    emit(state.copyWith(password: v));
  }

  void updateConfirm(String v) {
    if (isClosed) return;
    emit(state.copyWith(confirmPassword: v));
  }

  void updateTermsAgreement(bool? value) {
    if (isClosed) return;
    emit(state.copyWith(agreeToTerms: value ?? false));
  }

  void clearError() {
    if (isClosed) return;
    emit(state.copyWith(errorMessage: null));
  }

  // ==================== Check Google User====================

  Future<void> checkGoogleUser() async {
    final user = Supabase.instance.client.auth.currentUser;

    if (user != null) {
      if (isClosed) return;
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
  }

  // ==================== Google Sign Up ====================
  Future<void> signUpWithGoogle() async {
    if (isClosed) return;
    emit(state.copyWith(loading: true, errorMessage: null));

    try {
      await _repository.signInWithGoogle();
      final user = Supabase.instance.client.auth.currentUser;
      if (user != null) {
        if (isClosed) return;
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
      if (isClosed) return;
      emit(
        state.copyWith(errorMessage: "Google Sign In failed: ${e.toString()}"),
      );
    } finally {
      if (isClosed) return;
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
    print("SUBMIT START");

    if (isClosed) return;
    emit(state.copyWith(loading: true, errorMessage: null));

    try {
      User? currentUser;

      /// EMAIL SIGNUP
      if (!state.isGoogleUser) {
        print("EMAIL SIGNUP");

        final response = await _repository.signUpWithEmail(
          email: state.email,
          password: state.password,
          fullName: state.name,
        );

        currentUser = response.user;

        print("USER => $currentUser");

        if (currentUser == null) {
          throw Exception("Failed to create account");
        }
      } else {
        print("GOOGLE USER");

        currentUser = Supabase.instance.client.auth.currentUser;

        print("CURRENT USER => $currentUser");

        if (currentUser == null) {
          throw Exception("Google authentication failed");
        }
      }

      /// IMAGE
      String? imageUrl;

      if (state.idImagePath != null) {
        print("UPLOAD IMAGE");

        imageUrl = await _repository.uploadStudentId(
          state.idImagePath!,
          currentUser.id,
        );

        print("IMAGE URL => $imageUrl");
      }

      /// SAVE PROFILE
      print("SAVE PROFILE");

      await _repository.saveUserProfile(
        userId: currentUser.id,

        fullName: state.name,

        email: state.email,

        university: state.university!,

        faculty: state.faculty!,

        studentIdUrl: imageUrl ?? '',
      );

      print("PROFILE SAVED");

      if (isClosed) return;
      emit(state.copyWith(success: true));
    } catch (e) {
      print("ERROR => $e");

      if (isClosed) return;
      emit(state.copyWith(errorMessage: e.toString()));
    } finally {
      if (isClosed) return;
      emit(state.copyWith(loading: false));
    }
  }
}

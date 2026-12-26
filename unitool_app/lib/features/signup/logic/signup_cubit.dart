import 'package:bloc/bloc.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:unitool_app/core/helpers/app_regex.dart';
import 'package:unitool_app/features/signup/data/repos/signup_repository.dart';
import 'signup_state.dart';

class SignupCubit extends Cubit<SignupState> {
  final SignupRepository _repository = SignupRepository();

  SignupCubit() : super(const SignupState());

  void nextStep() {
    if (isClosed) return;

    final validationMessage = validateStep();
    if (validationMessage != null) {
      emit(state.copyWith(errorMessage: validationMessage));
      return;
    }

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

  void updateName(String value) {
    if (isClosed) return;
    emit(state.copyWith(name: value));
  }

  void updateEmail(String value) {
    if (isClosed) return;
    emit(state.copyWith(email: value));
  }

  void updateUniversity(String value) {
    if (isClosed) return;
    emit(state.copyWith(university: value, faculty: null));
  }

  void updateFaculty(String value) {
    if (isClosed) return;
    emit(state.copyWith(faculty: value));
  }

  void updateImage(String path) {
    if (isClosed) return;
    emit(state.copyWith(idImagePath: path));
  }

  void updatePassword(String value) {
    if (isClosed) return;
    emit(state.copyWith(password: value));
  }

  void updateConfirm(String value) {
    if (isClosed) return;
    emit(state.copyWith(confirmPassword: value));
  }

  void updateTermsAgreement(bool? value) {
    if (isClosed) return;
    emit(state.copyWith(agreeToTerms: value ?? false));
  }

  void clearError() {
    if (isClosed) return;
    emit(state.copyWith(errorMessage: null));
  }

  Future<void> checkGoogleUser() async {
    final user = Supabase.instance.client.auth.currentUser;

    if (user == null || isClosed) return;

    emit(
      state.copyWith(
        step: 1,
        name: user.userMetadata?['full_name'] ?? user.userMetadata?['name'] ?? '',
        email: user.email ?? '',
        isGoogleUser: true,
      ),
    );
  }

  Future<void> signUpWithGoogle() async {
    if (isClosed) return;
    emit(state.copyWith(loading: true, errorMessage: null));

    try {
      await _repository.signInWithGoogle();
      final user = Supabase.instance.client.auth.currentUser;
      if (user != null && !isClosed) {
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
    } catch (error) {
      if (isClosed) return;
      emit(state.copyWith(errorMessage: 'Google Sign In failed: $error'));
    } finally {
      if (!isClosed) emit(state.copyWith(loading: false));
    }
  }

  String? validateStep() {
    switch (state.step) {
      case 0:
        if (state.name.trim().length < 3) {
          return 'Full name must be at least 3 characters.';
        }
        if (!AppRegex.isEmailValid(state.email.trim())) {
          return 'Enter a valid university email.';
        }
        return null;
      case 1:
        if (state.university == null) {
          return 'Please select your university.';
        }
        if (state.faculty == null) {
          return 'Please select your faculty.';
        }
        if (state.idImagePath == null) {
          return 'Please upload your student ID.';
        }
        return null;
      case 2:
        if (!state.isGoogleUser && !AppRegex.isPasswordValid(state.password)) {
          return 'Password must be at least 8 characters and include uppercase, lowercase, number, and special character.';
        }
        if (!state.isGoogleUser && state.password != state.confirmPassword) {
          return 'Passwords do not match.';
        }
        if (!state.agreeToTerms) {
          return 'You must agree to the Terms and Privacy Policy.';
        }
        return null;
      default:
        return 'Invalid signup step.';
    }
  }

  Future<void> submit() async {
    if (isClosed) return;

    final validationMessage = validateStep();
    if (validationMessage != null) {
      emit(state.copyWith(errorMessage: validationMessage));
      return;
    }

    emit(state.copyWith(loading: true, errorMessage: null));

    try {
      final User currentUser;

      if (state.isGoogleUser) {
        final user = Supabase.instance.client.auth.currentUser;
        if (user == null) {
          throw Exception('Google authentication failed');
        }
        currentUser = user;
      } else {
        final response = await _repository.signUpWithEmail(
          email: state.email.trim(),
          password: state.password,
          fullName: state.name.trim(),
        );

        final user = response.user;
        if (user == null) {
          throw Exception('Failed to create account');
        }
        currentUser = user;
      }

      final imageUrl = state.idImagePath == null
          ? null
          : await _repository.uploadStudentId(
              state.idImagePath!,
              currentUser.id,
            );

      await _repository.saveUserProfile(
        userId: currentUser.id,
        fullName: state.name.trim(),
        email: state.email.trim(),
        university: state.university!,
        faculty: state.faculty!,
        studentIdUrl: imageUrl ?? '',
      );

      if (isClosed) return;
      emit(state.copyWith(success: true));
    } catch (error) {
      if (isClosed) return;
      emit(state.copyWith(errorMessage: error.toString()));
    } finally {
      if (!isClosed) emit(state.copyWith(loading: false));
    }
  }
}

import 'package:equatable/equatable.dart';

class SignupState extends Equatable {
  final int step;
  final String name;
  final String email;
  final String? university;
  final String? faculty;
  final String? idImagePath;
  final String password;
  final String confirmPassword;
  final bool loading;
  final bool agreeToTerms;
  final bool isGoogleUser;
  final String? errorMessage;
  final bool success;

  const SignupState({
    this.step = 0,
    this.name = '',
    this.email = '',
    this.university,
    this.faculty,
    this.idImagePath,
    this.password = '',
    this.confirmPassword = '',
    this.loading = false,
    this.agreeToTerms = false,
    this.isGoogleUser = false,
    this.errorMessage,
    this.success = false,
  });

  SignupState copyWith({
    int? step,
    String? name,
    String? email,
    String? university,
    String? faculty,
    String? idImagePath,
    String? password,
    String? confirmPassword,
    bool? loading,
    bool? agreeToTerms,
    bool? isGoogleUser,
    String? errorMessage,
    bool? success,
  }) {
    return SignupState(
      step: step ?? this.step,
      name: name ?? this.name,
      email: email ?? this.email,
      university: university ?? this.university,
      faculty: faculty ?? this.faculty,
      idImagePath: idImagePath ?? this.idImagePath,
      password: password ?? this.password,
      confirmPassword: confirmPassword ?? this.confirmPassword,
      loading: loading ?? this.loading,
      agreeToTerms: agreeToTerms ?? this.agreeToTerms,
      isGoogleUser: isGoogleUser ?? this.isGoogleUser,
      errorMessage: errorMessage,
      success: success ?? this.success,
    );
  }

  @override
  List<Object?> get props => [
    step,
    name,
    email,
    university,
    faculty,
    idImagePath,
    password,
    confirmPassword,
    loading,
    agreeToTerms,
    isGoogleUser,
    errorMessage,
    success,
  ];
}

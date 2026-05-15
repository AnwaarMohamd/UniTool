class SignupRequest {
  final String fullName;
  final String email;
  final String university;
  final String faculty;
  final String studentIdPath;

  SignupRequest({
    required this.fullName,
    required this.email,
    required this.university,
    required this.faculty,
    required this.studentIdPath,
  });
}
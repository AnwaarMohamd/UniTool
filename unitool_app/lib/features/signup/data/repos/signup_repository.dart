import 'dart:io';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:unitool_app/core/constants/app_strings.dart';

class SignupRepository {
  final SupabaseClient supabase = Supabase.instance.client;

  /// Sign up with Email & Password
  Future<AuthResponse> signUpWithEmail({
    required String email,
    required String password,
    required String fullName,
  }) async {
    return await supabase.auth.signUp(
      email: email,
      password: password,
      data: {'full_name': fullName},
    );
  }

  /// ====================== Google Sign In ======================
  Future<void> signInWithGoogle() async {
    try {
      await supabase.auth.signInWithOAuth(
        OAuthProvider.google,
        redirectTo: AppStrings.googleRedirectUrl,
      );
    } catch (e) {
      rethrow;
    }
  }

  /// Upload Student ID Image
  Future<String> uploadStudentId(String filePath, String userId) async {
    final fileName = '$userId/${DateTime.now().millisecondsSinceEpoch}.jpg';

    final bytes = await File(filePath).readAsBytes();

    await supabase.storage.from('student_ids').uploadBinary(
          fileName,
          bytes,
          fileOptions: const FileOptions(contentType: 'image/jpeg'),
        );

    return supabase.storage.from('student_ids').getPublicUrl(fileName);
  }

  /// Save User Profile
  Future<void> saveUserProfile({
    required String userId,
    required String fullName,
    required String email,
    required String university,
    required String faculty,
    required String studentIdUrl,
  }) async {
    await supabase.from('profiles').upsert({
      'id': userId,
      'full_name': fullName,
      'email': email,
      'university': university,
      'faculty': faculty,
      'student_id_path': studentIdUrl,
      'updated_at': DateTime.now().toIso8601String(),
    });
  }
}
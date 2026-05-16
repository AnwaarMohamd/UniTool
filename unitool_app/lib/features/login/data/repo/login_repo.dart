import 'package:supabase_flutter/supabase_flutter.dart';

class LoginRepo {
  final SupabaseClient supabase = Supabase.instance.client;

  /// Login
  Future<AuthResponse> login({
    required String email,
    required String password,
  }) async {
    return await supabase.auth.signInWithPassword(
      email: email,
      password: password,
    );
  }

  /// Google Login
  Future<void> signInWithGoogle() async {
    await supabase.auth.signInWithOAuth(OAuthProvider.google);
  }
}

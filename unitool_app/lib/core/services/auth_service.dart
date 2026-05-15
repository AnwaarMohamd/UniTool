import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:unitool_app/features/signup/ui/signup_screen.dart';

class AuthService {
  static final SupabaseClient _supabase = Supabase.instance.client;

  /// يُستدعى في main.dart أو بعد تسجيل الدخول
  static void setupAuthListener(BuildContext context) {
    _supabase.auth.onAuthStateChange.listen((data) async {
      final session = data.session;
      final user = session?.user;

      if (user != null) {
        await _handleUserAfterAuth(context, user);
      }
    });
  }

  static Future<void> _handleUserAfterAuth(
    BuildContext context,
    User user,
  ) async {
    try {
      // جلب البروفايل من جدول profiles
      final response = await Supabase.instance.client
          .from('profiles')
          .select()
          .eq('id', user.id)
          .maybeSingle();

      final bool isProfileComplete =
          response != null &&
          response['university'] != null &&
          response['faculty'] != null &&
          response['student_id_url'] != null;

      if (!isProfileComplete) {
        // لو البروفايل ناقص → نروح لصفحة Signup (University Step)
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => const SignupScreen()),
        );
      } else {
        // لو كامل → نروح للـ Home
        Navigator.pushReplacementNamed(context, '/home');
      }
    } catch (e) {
      // في حالة خطأ، نروح للـ Signup كـ fallback
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const SignupScreen()),
      );
    }
  }
}

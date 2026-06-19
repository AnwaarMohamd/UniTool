// lib/core/services/auth_gate_screen.dart
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:unitool_app/core/theme/app_color.dart';

class AuthGateScreen extends StatefulWidget {
  const AuthGateScreen({super.key});

  @override
  State<AuthGateScreen> createState() => _AuthGateScreenState();
}

class _AuthGateScreenState extends State<AuthGateScreen> {
  @override
  void initState() {
    super.initState();
    // Ensure navigation happens after the first frame is rendered
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkUser();
    });
  }

  Future<void> _checkUser() async {
    debugPrint("AUTH GATE START");

    final supabase = Supabase.instance.client;
    final user = supabase.auth.currentUser;

    debugPrint("USER => $user");

    /// 1. المستخدم لم يسجل الدخول -> الذهاب لشاشة الـ Login
    if (user == null) {
      debugPrint("GO LOGIN");
      _navigateTo('/login');
      return;
    }

    try {
      final profile = await supabase
          .from('profiles')
          .select()
          .eq('id', user.id)
          .maybeSingle();

      debugPrint("PROFILE => $profile");

      final isProfileComplete =
          profile != null &&
          profile['university'] != null &&
          profile['faculty'] != null &&
          (profile['student_id_path'] != null ||
              profile['is_verified'] == true);

      /// 2. الحساب كامل -> الذهاب للـ Main Shell
      if (isProfileComplete) {
        debugPrint("GO MAIN SHELL");
        _navigateTo('/mainShell');
      } else {
        /// 3. الحساب غير مكتمل البيانات -> إعادته لتكملة البيانات
        debugPrint("GO COMPLETE PROFILE");
        _navigateTo('/register');
      }
    } catch (e) {
      debugPrint("ERROR => $e");
      _navigateTo('/login');
    }
  }

  /// دالة توجيه نظيفة تعتمد على الـ Named Routes لتقليل الـ Hardcoded Widgets
  void _navigateTo(String routeName) {
    if (!mounted) return;

    Navigator.pushReplacementNamed(context, routeName);
  }

  @override
  Widget build(BuildContext context) {
    return const Scaffold(body: Center(child: CircularProgressIndicator(color: AppColors.primary)));
  }
}

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:unitool_app/features/login/ui/login_screen.dart';
import 'package:unitool_app/features/signup/ui/signup_screen.dart';
import 'package:unitool_app/features/tools/presentation/screens/home_screen.dart';

class AuthGateScreen extends StatefulWidget {
  const AuthGateScreen({super.key});

  @override
  State<AuthGateScreen> createState() => _AuthGateScreenState();
}

class _AuthGateScreenState
    extends State<AuthGateScreen> {

  @override
  void initState() {
    super.initState();

    _checkUser();
  }

  Future<void> _checkUser() async {

    print("AUTH GATE START");

    final supabase =
        Supabase.instance.client;

    final user =
        supabase.auth.currentUser;

    print("USER => $user");

    /// NOT LOGGED IN
    if (user == null) {

      print("GO LOGIN");

      _go(const LoginScreen());
      return;
    }

    try {

      final profile = await supabase
          .from('profiles')
          .select()
          .eq('id', user.id)
          .maybeSingle();

      print("PROFILE => $profile");

      final isProfileComplete =
          profile != null &&
          profile['university'] != null &&
          profile['faculty'] != null &&
          profile['student_id_url'] != null;

      if (isProfileComplete) {

        print("GO HOME");

        _go(const HomeScreen());

      } else {

        print("GO SIGNUP");

        _go(const SignupScreen());
      }

    } catch (e) {

      print("ERROR => $e");

      _go(const LoginScreen());
    }
  }

  void _go(Widget page) {

    if (!mounted) return;

    Navigator.pushReplacement(
      context,

      MaterialPageRoute(
        builder: (_) => page,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {

    return const Scaffold(
      body: Center(
        child: CircularProgressIndicator(),
      ),
    );
  }
}
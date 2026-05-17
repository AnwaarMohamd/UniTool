import 'package:flutter/material.dart';
import 'package:unitool_app/core/services/auth_gate_screen.dart';
import 'package:unitool_app/features/onboarding/onboarding_screen.dart';
import 'package:unitool_app/features/onboarding/splash_screen.dart';
import 'package:unitool_app/features/signup/ui/signup_screen.dart';
import '../../features/login/ui/login_screen.dart';
import '../../features/auth/presentation/screens/terms_screen.dart';
import '../../features/auth/presentation/screens/privacy_screen.dart';
import '../../features/tools/presentation/screens/home_screen.dart';

class AppRouter {
  static Route onGenerateRoute(RouteSettings settings) {
    switch (settings.name) {
      case '/onboarding':
        return MaterialPageRoute(builder: (_) => const OnboardingScreen());
      case '/login':
        return MaterialPageRoute(builder: (_) => const LoginScreen());
      case '/register':
        return MaterialPageRoute(builder: (_) => const SignupScreen());
      case '/terms':
        return MaterialPageRoute(builder: (_) => const TermsScreen());
      case '/privacy':
        return MaterialPageRoute(builder: (_) => const PrivacyScreen());
      case '/home':
        return MaterialPageRoute(builder: (_) => const HomeScreen());
      case '/authGate':
        return MaterialPageRoute(builder: (_) => const AuthGateScreen());
      default:
        return MaterialPageRoute(builder: (_) => const SplashScreen());
    }
  }
}

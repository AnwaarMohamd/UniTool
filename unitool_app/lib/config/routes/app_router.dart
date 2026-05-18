// config/routes/app_router.dart
import 'package:flutter/material.dart';
import 'package:unitool_app/config/routes/main_navigation_shell.dart';
import 'package:unitool_app/core/services/auth_gate_screen.dart';
import 'package:unitool_app/features/onboarding/onboarding_screen.dart';
import 'package:unitool_app/features/onboarding/splash_screen.dart';
import 'package:unitool_app/features/signup/ui/signup_screen.dart';
import 'package:unitool_app/features/tools/presentation/screens/browse_all_tools_screen.dart'; // مسار شاشة عرض كل الأدوات
import '../../features/login/ui/login_screen.dart';
import '../../features/auth/presentation/screens/terms_screen.dart';
import '../../features/auth/presentation/screens/privacy_screen.dart';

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
      
      // الـ /home والـ /mainShell يقودان الآن إلى الـ Navigation Shell الأساسي للتطبيق
      case '/home':
      case '/mainShell':
        return MaterialPageRoute(builder: (_) => const MainNavigationShell());
        
      // إذا أردت فتح شاشة "Browse All" بشكل منفصل عبر الـ Navigator فوق الـ Nav bar بالكامل
      case '/browseAll':
        return MaterialPageRoute(builder: (_) => const BrowseAllToolsScreen());
        
      case '/authGate':
        return MaterialPageRoute(builder: (_) => const AuthGateScreen());
      default:
        return MaterialPageRoute(builder: (_) => const SplashScreen());
    }
  }
}
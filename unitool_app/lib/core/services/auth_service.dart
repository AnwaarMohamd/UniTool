// import 'package:flutter/material.dart';
// import 'package:supabase_flutter/supabase_flutter.dart';

// import 'package:unitool_app/core/services/navigation_service.dart';

// import 'package:unitool_app/features/signup/ui/signup_screen.dart';

// class AuthService {
//   static final SupabaseClient _supabase = Supabase.instance.client;

//   static void setupAuthListener() {
//     _supabase.auth.onAuthStateChange.listen((data) async {
//       final session = data.session;
//       final user = session?.user;

//       if (user != null) {
//         await _handleUserAfterAuth(user);
//       }
//     });
//   }

//   static Future<void> _handleUserAfterAuth(User user) async {
//     try {
//       final response = await Supabase.instance.client
//           .from('profiles')
//           .select()
//           .eq('id', user.id)
//           .maybeSingle();

//       final bool isProfileComplete =
//           response != null &&
//           response['university'] != null &&
//           response['faculty'] != null &&
//           response['student_id_url'] != null;

//       if (!isProfileComplete) {
//         NavigationService.navigatorKey.currentState!.pushReplacement(
//           MaterialPageRoute(builder: (_) => const SignupScreen()),
//         );
//       } else {
//         NavigationService.navigatorKey.currentState!.pushReplacementNamed(
//           '/home',
//         );
//       }
//     } catch (e) {
//       NavigationService.navigatorKey.currentState!.pushReplacement(
//         MaterialPageRoute(builder: (_) => const SignupScreen()),
//       );
//     }
//   }
// }

// config/routes/app_router.dart
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unitool_app/config/routes/main_navigation_shell.dart';
import 'package:unitool_app/features/chat/presentation/ui/ai_chat_page.dart';
import 'package:unitool_app/core/services/auth_gate_screen.dart';
import 'package:unitool_app/features/add_item/presentation/screens/add_item_master_screen.dart';
import 'package:unitool_app/features/home/data/models/home_tool_model.dart';
import 'package:unitool_app/features/onboarding/onboarding_screen.dart';
import 'package:unitool_app/features/notifications/presentation/notifications_screen.dart';
import 'package:unitool_app/features/onboarding/splash_screen.dart';
import 'package:unitool_app/features/product_datails/ui/product_details_screen.dart';
import 'package:unitool_app/features/share_hub/presentation/screens/share_hub_feed_screen.dart';
import 'package:unitool_app/features/share_hub/presentation/screens/need_details_screen.dart';
import 'package:unitool_app/features/share_hub/presentation/cubit/share_hub_cubit.dart';
import 'package:unitool_app/features/share_hub/data/repositories/share_hub_repository_impl.dart';
import 'package:unitool_app/features/share_hub/data/datasources/share_hub_remote_datasource.dart';
import 'package:unitool_app/features/signup/ui/signup_screen.dart';
import 'package:unitool_app/features/discover/presentation/screens/browse_all_tools_screen.dart';
import '../../features/login/ui/login_screen.dart';
import '../../features/privacy_terms/presentation/screens/terms_screen.dart';
import '../../features/privacy_terms/presentation/screens/privacy_screen.dart';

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
      case '/addItem':
        return MaterialPageRoute(builder: (_) => const AddItemMasterScreen());
      case '/aiChat':
        return MaterialPageRoute(builder: (_) => const AiChatPage());
      case '/notifications':
        return MaterialPageRoute(builder: (_) => NotificationsScreen());
      
      case '/shareHub':
        return MaterialPageRoute(
          builder: (_) => BlocProvider(
            create: (_) => ShareHubCubit(
              ShareHubRepositoryImpl(
                ShareHubRemoteDataSource(),
              ),
            )..loadRequests(),
            child: const ShareHubFeedScreen(),
          ),
        );

      case '/needDetails':
        final needId = settings.arguments as String? ?? '';
        return MaterialPageRoute(
          builder: (_) => BlocProvider(
            create: (_) => ShareHubCubit(
              ShareHubRepositoryImpl(
                ShareHubRemoteDataSource(),
              ),
            ),
            child: NeedDetailsScreen(needId: needId),
          ),
        );

      case '/home':
      case '/mainShell':
        return MaterialPageRoute(builder: (_) => const MainNavigationShell());

      case '/browseAll':
        final tools = settings.arguments as List<ToolModel>? ?? [];
        return MaterialPageRoute(
          builder: (_) => BrowseAllToolsScreen(tools: tools),
        );

      case '/productDetails':
        final arguments = settings.arguments;
        final ToolModel? tool = arguments is ToolModel
            ? arguments
            : arguments is Map
            ? arguments['tool'] as ToolModel?
            : null;

        if (tool == null) {
          return MaterialPageRoute(
            builder: (_) =>
                const Scaffold(body: Center(child: Text("Tool not found"))),
          );
        }
        return MaterialPageRoute(
          builder: (_) => ProductDetailsScreen(tool: tool),
        );

      case '/authGate':
        return MaterialPageRoute(builder: (_) => const AuthGateScreen());

      default:
        return MaterialPageRoute(builder: (_) => const SplashScreen());
    }
  }
}

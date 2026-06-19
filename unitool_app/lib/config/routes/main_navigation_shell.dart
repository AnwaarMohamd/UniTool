import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:remixicon/remixicon.dart';
import 'package:unitool_app/core/theme/app_color.dart';
import 'package:unitool_app/features/chat/presentation/ui/chat_list_screen.dart';
import 'package:unitool_app/features/home/data/repos/home_repository.dart';
import 'package:unitool_app/features/home/presentation/cubit/home_cubit.dart';
import 'package:unitool_app/features/home/presentation/ui/home_screen.dart';
import 'package:unitool_app/features/my_tools/presentation/my_tools_screen.dart';
import 'package:unitool_app/features/orders_history/presentation/screens/my_orders_and_rentals_screen.dart';
import 'package:unitool_app/features/profile/presentation/ui/profile_screen.dart';
import 'package:unitool_app/shared/widgets/bottom_nav_bar.dart';

class MainNavigationShell extends StatefulWidget {
  const MainNavigationShell({super.key});

  @override
  State<MainNavigationShell> createState() => _MainNavigationShellState();
}

class _MainNavigationShellState extends State<MainNavigationShell> {
  int _currentIndex = 0;

  void _onTabTapped(int index) {
    setState(() => _currentIndex = index);
  }

  void _handleBack() {
    if (_currentIndex == 0) {
      SystemNavigator.pop();
      return;
    }
    setState(() => _currentIndex = 0);
  }

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider<HomeCubit>(
          create: (context) => HomeCubit(HomeRepository())..loadHomeContent(),
        ),
      ],
      child: PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, result) {
          if (!didPop) _handleBack();
        },
        child: Scaffold(
          backgroundColor: AppColors.background,
          body: IndexedStack(
            index: _currentIndex,
            children: [
              HomeScreen(
                onBrowseTap: (filteredTools) {
                  Navigator.pushNamed(
                    context,
                    '/browseAll',
                    arguments: filteredTools,
                  );
                },
              ),
              const MyOrdersAndRentalsScreen(
                isEmbedded: true,
              ), // الترتيب الجديد: Orders رقم 1
              const MyToolsScreen(
                isEmbedded: true,
              ), // الترتيب الجديد: My Tools رقم 2
              const ChatListScreen(), // الترتيب الجديد: Messages رقم 3
              const ProfileScreen(), // الترتيب الجديد: Profile رقم 4
            ],
          ),
          floatingActionButton: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _AiAssistantFab(
                onPressed: () {
                  Navigator.pushNamed(context, '/aiChat');
                },
              ),
              const SizedBox(height: 14),
              FloatingActionButton(
                heroTag: 'add_item_fab',
                onPressed: () => Navigator.pushNamed(context, '/addItem'),
                backgroundColor: AppColors.primary,
                elevation: 6,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(18),
                ),
                child: const Icon(
                  Remix.add_fill,
                  color: Colors.white,
                  size: 30,
                ),
              ),
            ],
          ),
          bottomNavigationBar: CustomBottomNavBar(
            currentIndex: _currentIndex,
            onTap: _onTabTapped,
          ),
        ),
      ),
    );
  }
}

class _AiAssistantFab extends StatelessWidget {
  const _AiAssistantFab({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: AppColors.secondary.withValues(alpha: 0.35),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: FloatingActionButton(
        heroTag: 'ai_assistant_fab',
        onPressed: onPressed,
        backgroundColor: AppColors.secondary,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(
            color: Colors.white.withValues(alpha: 0.35),
            width: 1.4,
          ),
        ),
        child: Stack(
          alignment: Alignment.center,
          children: [
            const Icon(Remix.robot_2_fill, color: Colors.white, size: 24),
            Positioned(
              right: 8,
              top: 8,
              child: Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  color: AppColors.accent,
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 1),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

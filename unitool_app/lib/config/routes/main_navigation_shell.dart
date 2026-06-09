import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:remixicon/remixicon.dart';
import 'package:unitool_app/core/theme/app_color.dart';
import 'package:unitool_app/features/home/data/models/home_tool_model.dart';
import 'package:unitool_app/features/home/data/repos/home_repository.dart';
import 'package:unitool_app/features/home/presentation/cubit/home_cubit.dart';
import 'package:unitool_app/features/home/presentation/ui/home_screen.dart';
import 'package:unitool_app/features/chat/chat_list_screen.dart';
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

  void _openBrowseAll(List<ToolModel> _) {
    Navigator.pushNamed(context, '/browseAll');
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
              HomeScreen(onViewAllPressed: _openBrowseAll),
              const MyOrdersAndRentalsScreen(isEmbedded: true),
              const SizedBox.shrink(),
              const ChatListScreen(),
              const ProfileScreen(),
            ],
          ),
          floatingActionButton: FloatingActionButton(
            onPressed: () => Navigator.pushNamed(context, '/addItem'),
            backgroundColor: AppColors.primary,
            elevation: 4,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Icon(Remix.add_fill, color: Colors.white, size: 32),
          ),
          floatingActionButtonLocation:
              FloatingActionButtonLocation.centerDocked,
          bottomNavigationBar: CustomBottomNavBar(
            currentIndex: _currentIndex,
            onTap: _onTabTapped,
          ),
        ),
      ),
    );
  }
}

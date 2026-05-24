// lib/features/navigation/main_navigation_shell.dart
import 'package:flutter/material.dart';
import 'package:unitool_app/core/theme/app_color.dart';
import 'package:unitool_app/features/chat/chat_list_screen.dart';
import 'package:unitool_app/features/home/data/models/home_tool_model.dart';
import 'package:unitool_app/features/home/presentation/ui/home_screen.dart';
import 'package:unitool_app/features/profile/presentation/ui/profile_screen.dart';
import 'package:unitool_app/features/tools/presentation/screens/browse_all_tools_screen.dart';
import 'package:unitool_app/shared/widgets/bottom_nav_bar.dart';

class MainNavigationShell extends StatefulWidget {
  const MainNavigationShell({super.key});

  @override
  State<MainNavigationShell> createState() => _MainNavigationShellState();
}

class _MainNavigationShellState extends State<MainNavigationShell> {
  int _currentIndex = 0;
  List<ToolModel> _allTools = []; // ← حفظ الأدوات هنا

  late final List<Widget> _pages;

  @override
  void initState() {
    super.initState();
    _pages = [
      HomeScreen(
        onViewAllPressed: () => _onTabTapped(1),
      ),
      BrowseAllToolsScreen(tools: _allTools), // ← تمرير القائمة
      const Center(child: Text("Add Tool Screen Placeholder")),
      const ChatListScreen(),
      const ProfileScreen(),
    ];
  }

  void _onTabTapped(int index) {
    setState(() {
      _currentIndex = index;
    });
  }

  // دالة جديدة لتحديث قائمة الأدوات من HomeCubit
  void updateTools(List<ToolModel> tools) {
    setState(() {
      _allTools = tools;
      // تحديث الصفحة الثانية (BrowseAll) بالبيانات الجديدة
      _pages[1] = BrowseAllToolsScreen(tools: tools);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: IndexedStack(index: _currentIndex, children: _pages),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _onTabTapped(2),
        backgroundColor: AppColors.primary,
        elevation: 4,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        child: const Icon(Icons.add, color: Colors.white, size: 32),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
      bottomNavigationBar: CustomBottomNavBar(
        currentIndex: _currentIndex,
        onTap: _onTabTapped,
      ),
    );
  }
}
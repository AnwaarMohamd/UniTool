// lib/features/navigation/main_navigation_shell.dart
import 'package:flutter/material.dart';
import 'package:unitool_app/core/theme/app_color.dart';
import 'package:unitool_app/features/chat/chat_list_screen.dart';
import 'package:unitool_app/features/home/presentation/ui/home_screen.dart'; // تأكد من مطابقة مسار الـ HomeScreen الحالية لديك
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
  late final List<Widget> _pages;

  @override
  void initState() {
    super.initState();
    _pages = [
      // تذكير: مررنا كولباك للـ HomeScreen لتغيير التاب لـ 1 عند الضغط على See All
      HomeScreen(onViewAllPressed: () => _onTabTapped(1)),
      const BrowseAllToolsScreen(), // تابة البحث والاستعراض (رقم 1)
      const Center(
        child: Text("Add Tool Screen Placeholder"),
      ), // تابة الـ FAB (رقم 2)
      const ChatListScreen(), // تابة الشات (رقم 3)
      const ProfileScreen(), // تابة البروفايل (رقم 4)
    ];
  }

  void _onTabTapped(int index) {
    setState(() {
      _currentIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: IndexedStack(index: _currentIndex, children: _pages),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _onTabTapped(2), // الانتقال لصفحة إضافة أداة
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

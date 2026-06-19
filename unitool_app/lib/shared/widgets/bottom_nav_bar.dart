import 'package:flutter/material.dart';
import 'package:remixicon/remixicon.dart';
import 'package:unitool_app/core/theme/app_color.dart';

class CustomBottomNavBar extends StatelessWidget {
  const CustomBottomNavBar({
    super.key,
    required this.currentIndex,
    required this.onTap,
  });

  final int currentIndex;
  final ValueChanged<int> onTap;

  // القائمة الجديدة بالترتيب المطلوب
  static const _items = [
    _NavItem(
      index: 0,
      icon: Remix.home_5_line,
      activeIcon: Remix.home_5_fill,
      label: 'Home',
    ),
    _NavItem(
      index: 1,
      icon: Remix.receipt_line,
      activeIcon: Remix.receipt_fill,
      label: 'Orders',
    ),
    _NavItem(
      index: 2,
      icon: Remix.tools_line,
      activeIcon: Remix.tools_fill,
      label: 'My Tools',
    ),
    _NavItem(
      index: 3,
      icon: Remix.message_3_line,
      activeIcon: Remix.message_3_fill,
      label: 'Messages',
    ),
    _NavItem(
      index: 4,
      icon: Remix.user_6_line, // أيقونة البروفايل الجديدة
      activeIcon: Remix.user_6_fill,
      label: 'Profile',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(14, 0, 14, 22),
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(32),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.12),
            blurRadius: 28,
            spreadRadius: 1,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Row(
        children: _items
            .map(
              (item) => Expanded(
                child: _buildNavItem(
                  index: item.index,
                  icon: item.icon,
                  activeIcon: item.activeIcon,
                ),
              ),
            )
            .toList(growable: false),
      ),
    );
  }

  Widget _buildNavItem({
    required int index,
    required IconData icon,
    required IconData activeIcon,
  }) {
    final isSelected = currentIndex == index;

    return GestureDetector(
      onTap: () => onTap(index),
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeInOut,
        padding: const EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(
          color: isSelected
              ? AppColors.primary.withValues(alpha: 0.1)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(24),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedScale(
              scale: isSelected ? 1.08 : 1.0,
              duration: const Duration(milliseconds: 200),
              child: Icon(
                isSelected ? activeIcon : icon,
                color: isSelected ? AppColors.primary : Colors.grey.shade400,
                size: 24,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NavItem {
  const _NavItem({
    required this.index,
    required this.icon,
    required this.activeIcon,
    this.label,
  });

  final int index;
  final IconData icon;
  final IconData activeIcon;
  final String? label;
}

import 'package:flutter/material.dart';
import 'package:remixicon/remixicon.dart';
import 'package:unitool_app/core/theme/app_color.dart';

class CustomBottomNavBar extends StatelessWidget {
  const CustomBottomNavBar({
    super.key,
    required this.currentIndex,
    required this.onTap,
    this.unreadMessages = 0,
  });

  final int currentIndex;
  final ValueChanged<int> onTap;
  final int unreadMessages;

  // Original bottom navigation (5 tabs)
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
      icon: Remix.user_6_line,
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
                  badgeCount: item.index == 3 ? unreadMessages : 0,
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
    required int badgeCount,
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
            Stack(
              clipBehavior: Clip.none,
              children: [
                AnimatedScale(
                  scale: isSelected ? 1.08 : 1.0,
                  duration: const Duration(milliseconds: 200),
                  child: Icon(
                    isSelected ? activeIcon : icon,
                    color: isSelected
                        ? AppColors.primary
                        : Colors.grey.shade400,
                    size: 24,
                  ),
                ),
                if (badgeCount > 0)
                  Positioned(
                    right: -9,
                    top: -8,
                    child: Container(
                      constraints: const BoxConstraints(
                        minWidth: 18,
                        minHeight: 18,
                      ),
                      padding: const EdgeInsets.symmetric(horizontal: 5),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: AppColors.accent,
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(color: Colors.white, width: 1.5),
                      ),
                      child: Text(
                        badgeCount > 99 ? '99+' : badgeCount.toString(),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.w900,
                          height: 1,
                        ),
                      ),
                    ),
                  ),
              ],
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

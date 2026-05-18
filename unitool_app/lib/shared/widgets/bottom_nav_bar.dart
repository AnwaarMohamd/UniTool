// lib/shared/widgets/bottom_nav_bar.dart
import 'package:flutter/material.dart';
import 'package:remixicon/remixicon.dart';
import 'package:unitool_app/core/theme/app_color.dart';

class CustomBottomNavBar extends StatelessWidget {
  final int currentIndex;
  final Function(int) onTap;

  const CustomBottomNavBar({
    super.key,
    required this.currentIndex,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      // الكبسولة العائمة الكبيرة والمرتفعة بشكل فخم عن أسفل الشاشة
      margin: const EdgeInsets.only(left: 16, right: 16, bottom: 24),
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(36), // حواف دائرية انسيابية ملفتة
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withOpacity(0.12), // توهج خفيف ناعم بلون الهوية
            blurRadius: 30,
            spreadRadius: 1,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          // التابة الأولى: Home (أيقونة ذكية تتغير عند التحديد)
          _buildNavItem(
            index: 0,
            icon: Remix.home_5_line, // خطي ناعم
            activeIcon: Remix.home_5_fill, // ممتلئ فخم
          ),
          // التابة الثانية: Discover
          _buildNavItem(
            index: 1,
            icon: Remix.compass_4_line,
            activeIcon: Remix.compass_4_fill,
          ),
          
          // المساحة المخصصة ليتوسطها زر الـ + الكبير بتاعك بشكل متناسق
          const SizedBox(width: 48),
          
          // التابة الثالثة: Chats
          _buildNavItem(
            index: 3,
            icon: Remix.message_3_line,
            activeIcon: Remix.message_3_fill,
          ),
          // التابة الرابعة: Profile
          _buildNavItem(
            index: 4,
            icon: Remix.user_6_line,
            activeIcon: Remix.user_6_fill,
          ),
        ],
      ),
    );
  }

  Widget _buildNavItem({
    required int index,
    required IconData icon,
    required IconData activeIcon,
  }) {
    final bool isSelected = currentIndex == index;

    return GestureDetector(
      onTap: () => onTap(index),
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeInOut,
        padding: const EdgeInsets.all(12), // مساحة ضغط دائرية كبيرة ومريحة
        decoration: BoxDecoration(
          // كبسولة داخلية مضيئة تظهر بنعومة خلف الأيقونة النشطة
          color: isSelected ? AppColors.primary.withOpacity(0.12) : Colors.transparent,
          shape: BoxShape.circle,
        ),
        child: AnimatedScale(
          scale: isSelected ? 1.1 : 1.0, // تكبير تفاعلي انسيابي جداً للأيقونة
          duration: const Duration(milliseconds: 200),
          child: Icon(
            isSelected ? activeIcon : icon,
            color: isSelected ? AppColors.primary : Colors.grey.shade400,
            size: 28, // حجم كبير وواضح وبأعلى دقة بصرية
          ),
        ),
      ),
    );
  }
}
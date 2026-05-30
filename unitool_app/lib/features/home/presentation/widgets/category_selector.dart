import 'package:flutter/material.dart';
import 'package:remixicon/remixicon.dart';
import 'package:unitool_app/core/theme/app_color.dart';

class CategorySelector extends StatelessWidget {
  final String selectedCategory;
  final List<String> categories;
  final Function(String) onCategorySelected;

  const CategorySelector({
    super.key,
    required this.selectedCategory,
    required this.categories,
    required this.onCategorySelected,
  });

  IconData _iconForCategory(String category) {
    final catLower = category.toLowerCase().trim();

    if (catLower == 'all') {
      return Remix.apps_2_line;
    } else if (catLower.contains('electronic')) {
      return Remix.cpu_line;
    } else if (catLower.contains('tool')) {
      return Remix.tools_line;
    } else if (catLower.contains('book')) {
      return Remix.book_2_line;
    } else if (catLower.contains('lab') || catLower.contains('laboratory')) {
      return Remix.flask_line;
    } else if (catLower.contains('sport')) {
      return Remix.basketball_line;
    } else if (catLower.contains('art')) {
      return Remix.palette_line; // هيلقط "art supplies" علطول
    } else if (catLower.contains('medic')) {
      return Remix.heart_pulse_line;
    } else if (catLower.contains('engineer')) {
      return Remix.hammer_line;
    } else if (catLower.contains('camera') || catLower.contains('photograph')) {
      return Remix.camera_line;
    } else {
      return Remix.apps_2_line; // الأيقونة الافتراضية
    }
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 102,
      child: ListView.builder(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        itemCount: categories.length,
        itemBuilder: (context, index) {
          final category = categories[index];
          final isSelected = selectedCategory == category;

          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6),
            child: GestureDetector(
              onTap: () => onCategorySelected(category),
              child: SizedBox(
                width: 72,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 220),
                      curve: Curves.easeOut,
                      width: 58,
                      height: 58,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: isSelected
                            ? AppColors.primary
                            : const Color(0xFFE3F4F4),
                        border: Border.all(
                          color: isSelected
                              ? AppColors.primary
                              : Colors.white.withValues(alpha: 0.9),
                          width: 1.2,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: isSelected
                                ? AppColors.primary.withValues(alpha: 0.25)
                                : Colors.black.withValues(alpha: 0.04),
                            blurRadius: isSelected ? 12 : 8,
                            offset: const Offset(0, 5),
                          ),
                        ],
                      ),
                      child: Icon(
                        _iconForCategory(category),
                        color: isSelected ? Colors.white : AppColors.primary,
                        size: 24,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      category,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: isSelected
                            ? FontWeight.w700
                            : FontWeight.w500,
                        color: isSelected
                            ? AppColors.primary
                            : Colors.grey.shade700,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

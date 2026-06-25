import 'package:flutter/material.dart';
import 'package:remixicon/remixicon.dart';
import 'package:unitool_app/core/theme/app_color.dart';

class CategorySelector extends StatelessWidget {
  const CategorySelector({
    super.key,
    required this.selectedCategory,
    required this.categories,
    required this.onCategorySelected,
  });

  final String? selectedCategory;
  final List<String> categories;
  final ValueChanged<String?> onCategorySelected;

  IconData _iconForCategory(String category) {
    final catLower = category.toLowerCase().trim();

    if (catLower == 'all') {
      return Remix.apps_2_line;
    } else if (catLower.contains('electronic') || catLower.contains('gadget')) {
      return Remix.cpu_line;
    } else if (catLower.contains('tool')) {
      return Remix.tools_line;
    } else if (catLower.contains('book')) {
      return Remix.book_2_line;
    } else if (catLower.contains('lab')) {
      return Remix.flask_line;
    } else if (catLower.contains('sport')) {
      return Remix.basketball_line;
    } else if (catLower.contains('art')) {
      return Remix.palette_line;
    } else if (catLower.contains('camera') || catLower.contains('photograph')) {
      return Remix.camera_line;
    } else if (catLower.contains('music')) {
      return Remix.music_2_line;
    } else if (catLower.contains('game')) {
      return Remix.gamepad_line;
    } else if (catLower.contains('mobile')) {
      return Remix.smartphone_line;
    } else if (catLower.contains('printer')) {
      return Remix.printer_line;
    } else if (catLower.contains('calculat')) {
      return Remix.calculator_line;
    } else {
      return Remix.apps_2_line;
    }
  }

  bool _isSelected(String category) {
    if (category == 'All') {
      return selectedCategory == null || selectedCategory == 'All';
    }
    return selectedCategory == category;
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 90,
      child: ListView.builder(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        clipBehavior: Clip.none,
        itemCount: categories.length,
        itemBuilder: (context, index) {
          final category = categories[index];
          final isSelected = _isSelected(category);

          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 3),
            child: GestureDetector(
                onTap: () => onCategorySelected(category),
                child: AnimatedScale(
                  scale: isSelected ? 1.05 : 1.0,
                  duration: const Duration(milliseconds: 200),
                  curve: Curves.easeInOut,
                  child: SizedBox(
                    width: 68,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 220),
                          curve: Curves.easeOut,
                          width: 52,
                          height: 52,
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
                                    ? AppColors.primary.withValues(alpha: 0.4)
                                    : Colors.black.withValues(alpha: 0.04),
                                blurRadius: isSelected ? 14 : 6,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                      child: Icon(
                        _iconForCategory(category),
                        color: isSelected ? Colors.white : AppColors.primary,
                        size: 22,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      category,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight:
                            isSelected ? FontWeight.w700 : FontWeight.w500,
                        color: isSelected
                            ? AppColors.primary
                            : Colors.grey.shade700,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          );
        },
      ),
    );
  }
}

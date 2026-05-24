import 'package:flutter/material.dart';
import 'package:unitool_app/core/theme/app_color.dart';

class CategorySelector extends StatelessWidget {
  final String selectedCategory;
  final Function(String) onCategorySelected;

  CategorySelector({
    super.key,
    required this.selectedCategory,
    required this.onCategorySelected,
  });

  // إضافة فئات جديدة ومنوعة للطلاب
  final List<Map<String, dynamic>> _categories = [
    {"name": "All", "icon": Icons.grid_view_rounded},
    {"name": "Electronics", "icon": Icons.memory_outlined},
    {"name": "Medical", "icon": Icons.health_and_safety_outlined},
    {"name": "Lab", "icon": Icons.science_outlined},
    {"name": "Drawing", "icon": Icons.architecture_outlined},
    {"name": "Photography", "icon": Icons.camera_alt_outlined},
    {"name": "Books", "icon": Icons.menu_book_outlined},
  ];

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 100,
      child: ListView.builder(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        itemCount: _categories.length,
        itemBuilder: (context, index) {
          final cat = _categories[index];
          bool isTarget = selectedCategory == cat["name"];
          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Column(
              children: [
                GestureDetector(
                  onTap: () => onCategorySelected(cat["name"]),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 250),
                    curve: Curves.easeInOut,
                    height: 62,
                    width: 62,
                    decoration: BoxDecoration(
                      color: isTarget
                          ? AppColors.primary
                          : const Color(0xFFE3F4F4),
                      borderRadius: BorderRadius.circular(22),
                      boxShadow: isTarget
                          ? [
                              BoxShadow(
                                color: AppColors.primary.withOpacity(0.3),
                                blurRadius: 8,
                                offset: const Offset(0, 4),
                              ),
                            ]
                          : null,
                    ),
                    child: Icon(
                      cat["icon"],
                      color: isTarget ? Colors.white : AppColors.primary,
                      size: 26,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  cat["name"],
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: isTarget ? FontWeight.w600 : FontWeight.w500,
                    color: isTarget ? AppColors.primary : Colors.grey.shade600,
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

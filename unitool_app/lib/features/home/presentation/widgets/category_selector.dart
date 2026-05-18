// lib/features/home/presentation/widgets/category_selector.dart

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

  final List<Map<String, dynamic>> _categories = [
    {"name": "All", "icon": Icons.build_outlined},
    {"name": "Electronics", "icon": Icons.memory_outlined},
    {"name": "Lab", "icon": Icons.science_outlined},
    {"name": "Drawing", "icon": Icons.architecture_outlined},
  ];

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 95,
      child: ListView.builder(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        itemCount: _categories.length,
        itemBuilder: (context, index) {
          final cat = _categories[index];
          bool isTarget = selectedCategory == cat["name"];
          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6),
            child: Column(
              children: [
                GestureDetector(
                  onTap: () => onCategorySelected(cat["name"]),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    height: 60,
                    width: 60,
                    decoration: BoxDecoration(
                      color: isTarget
                          ? AppColors.primary
                          : const Color(0xFFE3F4F4),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Icon(
                      cat["icon"],
                      color: isTarget ? Colors.white : AppColors.primary,
                      size: 26,
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  cat["name"],
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: isTarget ? FontWeight.w600 : FontWeight.normal,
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

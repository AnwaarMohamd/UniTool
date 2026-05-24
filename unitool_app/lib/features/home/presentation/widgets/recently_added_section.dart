import 'package:flutter/material.dart';
import 'package:unitool_app/core/theme/app_text_styles.dart';
import 'package:unitool_app/features/home/data/models/home_tool_model.dart';
import 'package:unitool_app/features/home/presentation/widgets/tool_card.dart';

class RecentlyAddedSection extends StatelessWidget {
  final List<ToolModel> tools;
  final List<String> favoriteIds;
  final Function(String) onFavToggle;
  final VoidCallback onViewAllPressed;

  const RecentlyAddedSection({
    super.key,
    required this.tools,
    required this.favoriteIds,
    required this.onFavToggle,
    required this.onViewAllPressed,
  });

  @override
  Widget build(BuildContext context) {
    final displayedTools = tools.take(4).toList();

    if (displayedTools.isEmpty) {
      return const SizedBox(
        height: 100,
        child: Center(child: Text("No tools recently added in this category")),
      );
    }

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text("Recently Added", style: AppTextStyles.heading2),
              TextButton(
                onPressed: onViewAllPressed,
                child: const Text(
                  "See all",
                  style: TextStyle(
                    color: Colors.cyan,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              childAspectRatio:
                  0.70, // تم تكبير الـ Ratio شوية عشان بيانات المالك تحت الصورة تاخد راحتها وميحصلش Overflow
              crossAxisSpacing: 16,
              mainAxisSpacing: 16,
            ),
            itemCount: displayedTools.length,
            itemBuilder: (context, index) {
              final tool = displayedTools[index];
              return ToolCard(
                tool: tool,
                isFavorite: favoriteIds.contains(tool.id),
                onFavoriteToggle: () => onFavToggle(tool.id),
              );
            },
          ),
        ),
      ],
    );
  }
}

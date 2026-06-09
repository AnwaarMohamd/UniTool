import 'package:flutter/material.dart';
import 'package:unitool_app/core/theme/app_text_styles.dart';
import 'package:unitool_app/features/home/data/models/home_tool_model.dart';
import 'package:unitool_app/features/home/presentation/widgets/tool_card.dart';

class RecentlyAddedSection extends StatelessWidget {
  final String title;
  final String emptyMessage;
  final List<ToolModel> tools;
  final List<String> favoriteIds;
  final Function(String) onFavToggle;
  final VoidCallback onViewAllPressed;

  const RecentlyAddedSection({
    super.key,
    this.title = 'Available For Rent',
    this.emptyMessage = 'No available listings in this section',
    required this.tools,
    required this.favoriteIds,
    required this.onFavToggle,
    required this.onViewAllPressed,
  });

  @override
  Widget build(BuildContext context) {
    final displayedTools = tools.take(4).toList();

    if (displayedTools.isEmpty) {
      return SizedBox(
        height: 100,
        child: Center(
          child: Text(emptyMessage, style: TextStyle(color: Colors.grey)),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Header
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(title, style: AppTextStyles.heading2),

              // 🔥 improved See All button
              InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: () {
                  onViewAllPressed();
                },
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  child: Row(
                    children: const [
                      Text(
                        "See all",
                        style: TextStyle(
                          color: Colors.cyan,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      SizedBox(width: 4),
                      Icon(
                        Icons.arrow_forward_ios,
                        size: 12,
                        color: Colors.cyan,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 4),

        // Grid
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              childAspectRatio: 0.70,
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

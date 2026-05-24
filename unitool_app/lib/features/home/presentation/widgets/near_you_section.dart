import 'package:flutter/material.dart';
import 'package:unitool_app/core/theme/app_color.dart';
import 'package:unitool_app/core/theme/app_text_styles.dart';
import 'package:unitool_app/features/home/data/models/home_tool_model.dart';
import 'package:unitool_app/features/home/presentation/widgets/tool_card.dart';

class NearYouSection extends StatelessWidget {
  final List<ToolModel> tools;
  final List<String> favoriteIds;
  final Function(String) onFavToggle;

  const NearYouSection({
    super.key,
    required this.tools,
    required this.favoriteIds,
    required this.onFavToggle,
  });

  @override
  Widget build(BuildContext context) {
    if (tools.isEmpty) return const SizedBox();

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.only(
            top: 24,
            left: 24,
            right: 24,
            bottom: 8,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text("Near You", style: AppTextStyles.heading2),
              TextButton(
                onPressed: () {},
                child: const Text(
                  "View map",
                  style: TextStyle(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
        SizedBox(
          height:
              270, // زيادة الارتفاع ليتناسب مع كارت الـ UI المحدث وبيانات المالك
          child: ListView.builder(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            itemCount: tools.length,
            itemBuilder: (context, index) {
              final tool = tools[index];
              return Container(
                width: 190,
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: ToolCard(
                  tool: tool,
                  isFavorite: favoriteIds.contains(tool.id),
                  onFavoriteToggle: () => onFavToggle(tool.id),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

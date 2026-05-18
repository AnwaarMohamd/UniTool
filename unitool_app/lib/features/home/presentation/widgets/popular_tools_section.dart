// lib/features/home/presentation/widgets/popular_tools_section.dart

import 'package:flutter/material.dart';
import 'package:unitool_app/core/theme/app_color.dart';
import 'package:unitool_app/core/theme/app_text_styles.dart';
import 'package:unitool_app/features/tools/data/models/tool_model.dart';
import 'package:unitool_app/features/tools/presentation/widgets/tool_card.dart';

class PopularToolsSection extends StatelessWidget {
  final List<ToolModel> tools;
  final VoidCallback onViewAllPressed;

  const PopularToolsSection({
    super.key,
    required this.tools,
    required this.onViewAllPressed,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text("Popular Tools", style: AppTextStyles.heading2),
              TextButton(
                onPressed: onViewAllPressed,
                child: const Text(
                  "See all",
                  style: TextStyle(
                    color: AppColors.primary,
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
              childAspectRatio: 0.76,
              crossAxisSpacing: 16,
              mainAxisSpacing: 16,
            ),
            itemCount: tools.take(4).length,
            itemBuilder: (context, index) => ToolCard(tool: tools[index]),
          ),
        ),
      ],
    );
  }
}

// lib/features/home/presentation/widgets/near_you_section.dart

import 'package:flutter/material.dart';
import 'package:unitool_app/core/theme/app_color.dart';
import 'package:unitool_app/core/theme/app_text_styles.dart';
import 'package:unitool_app/features/tools/data/models/tool_model.dart';
import 'package:unitool_app/features/tools/presentation/widgets/tool_card.dart';

class NearYouSection extends StatelessWidget {
  final List<ToolModel> tools;

  const NearYouSection({super.key, required this.tools});

  @override
  Widget build(BuildContext context) {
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
                onPressed: () {}, // مسؤولة عن فتح الخريطة مستقبلاً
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
          height: 250,
          child: ListView.builder(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            itemCount: tools.length,
            itemBuilder: (context, index) {
              return Container(
                width: 190,
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: ToolCard(tool: tools[index]),
              );
            },
          ),
        ),
      ],
    );
  }
}

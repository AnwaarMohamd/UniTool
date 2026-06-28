import 'package:flutter/material.dart';
import 'package:unitool_app/core/theme/app_text_styles.dart';
import 'package:unitool_app/features/home/data/models/home_tool_model.dart';

class TitleWidget extends StatelessWidget {
  final ToolModel tool;

  const TitleWidget({super.key, required this.tool});

  @override
  Widget build(BuildContext context) {
    return Text(
      tool.title,
      style: AppTextStyles.heading1.copyWith(
        color: tool.available ? null : const Color(0xFF455154),
        fontSize: 28,
        fontWeight: FontWeight.bold,
        letterSpacing: -0.5,
      ),
    );
  }
}

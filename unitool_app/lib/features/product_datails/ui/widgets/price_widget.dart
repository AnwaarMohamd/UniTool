import 'package:flutter/material.dart';
import 'package:unitool_app/core/theme/app_color.dart';
import 'package:unitool_app/features/home/data/models/home_tool_model.dart';

class PriceWidget extends StatelessWidget {
  final ToolModel tool;

  const PriceWidget({super.key, required this.tool});

  @override
  Widget build(BuildContext context) {
    final priceColor = tool.available
        ? AppColors.primary
        : const Color(0xFF3F6668);

    return RichText(
      text: TextSpan(
        style: const TextStyle(fontFamily: 'Default'),
        children: [
          TextSpan(
            text: "${tool.price.toStringAsFixed(0)}",
            style: const TextStyle(
              fontSize: 34,
              fontWeight: FontWeight.w900,
              letterSpacing: -0.5,
            ).copyWith(color: priceColor),
          ),
          TextSpan(
            text: " EGP",
            style: TextStyle(
              fontSize: 14,
              color: Colors.grey[500],
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}

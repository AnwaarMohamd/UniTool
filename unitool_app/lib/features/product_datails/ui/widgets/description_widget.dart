import 'package:flutter/material.dart';
import 'package:unitool_app/features/home/data/models/home_tool_model.dart';

class DescriptionWidget extends StatelessWidget {
  final ToolModel tool;

  const DescriptionWidget({super.key, required this.tool});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text("Description",
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        const SizedBox(height: 10),
        Text(
          tool.description,
          style: TextStyle(height: 1.6, color: Colors.grey[600]),
        ),
      ],
    );
  }
}
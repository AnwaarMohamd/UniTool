import 'package:flutter/material.dart';
import 'package:remixicon/remixicon.dart';
import 'package:unitool_app/features/home/data/models/home_tool_model.dart';

class OwnerInfoWidget extends StatelessWidget {
  final ToolModel tool;

  const OwnerInfoWidget({super.key, required this.tool});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.grey[100],
        borderRadius: BorderRadius.circular(24),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 26,
            backgroundImage: NetworkImage(tool.ownerAvatar),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(tool.ownerName,
                    style: const TextStyle(fontWeight: FontWeight.bold)),
                Text(tool.ownerUniversity,
                    style: TextStyle(color: Colors.grey[500], fontSize: 12)),
              ],
            ),
          ),
          Icon(Remix.arrow_right_s_line, color: Colors.grey),
        ],
      ),
    );
  }
}
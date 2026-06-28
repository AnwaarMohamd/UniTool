import 'package:flutter/material.dart';
import 'package:remixicon/remixicon.dart';
import 'package:unitool_app/features/home/data/models/home_tool_model.dart';

class ImageHeaderWidget extends StatelessWidget {
  final ToolModel tool;
  final String? heroTag;

  const ImageHeaderWidget({super.key, required this.tool, this.heroTag});

  @override
  Widget build(BuildContext context) {
    return SliverAppBar(
      expandedHeight: 360,
      pinned: true,
      automaticallyImplyLeading: false,
      backgroundColor: Colors.white,
      elevation: 0,
      flexibleSpace: FlexibleSpaceBar(
        background: ClipRRect(
          borderRadius: const BorderRadius.vertical(
            bottom: Radius.circular(32),
          ),
          child: Hero(
            tag: heroTag ?? 'tool-img-${tool.id}',
            child: Stack(
              fit: StackFit.expand,
              children: [
                Image.network(
                  tool.imageUrl,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => Container(
                    color: Colors.grey.shade200,
                    child: const Icon(
                      Remix.image_line,

                      color: Colors.grey,
                      size: 40,
                    ),
                  ),
                ),
                if (!tool.available)
                  Container(color: Colors.black.withValues(alpha: 0.28)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

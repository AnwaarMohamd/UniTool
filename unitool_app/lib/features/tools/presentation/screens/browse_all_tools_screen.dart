// lib/features/tools/presentation/screens/browse_all_tools_screen.dart
import 'package:flutter/material.dart';
import 'package:unitool_app/core/theme/app_color.dart';
import 'package:unitool_app/core/theme/app_spacing.dart';
import 'package:unitool_app/features/home/data/models/home_tool_model.dart';
import 'package:unitool_app/features/home/presentation/widgets/tool_card.dart';

class BrowseAllToolsScreen extends StatelessWidget {
  final List<ToolModel> tools;

  const BrowseAllToolsScreen({super.key, this.tools = const []});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text("Browse All Tools", style: TextStyle(fontWeight: FontWeight.bold)),
        elevation: 0,
      ),
      body: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              decoration: InputDecoration(
                hintText: "Search for equipment, kits...",
                prefixIcon: const Icon(Icons.search),
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
              ),
            ),
            AppSpacing.verticalS16,
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text("${tools.length} tools available", style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                IconButton(icon: const Icon(Icons.tune), onPressed: () {}),
              ],
            ),
            Expanded(
              child: tools.isEmpty
                  ? const Center(child: Text("No tools available yet", style: TextStyle(fontSize: 18)))
                  : GridView.builder(
                      padding: const EdgeInsets.only(bottom: 80),
                      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 2,
                        childAspectRatio: 0.72,
                        crossAxisSpacing: 12,
                        mainAxisSpacing: 16,
                      ),
                      itemCount: tools.length,
                      itemBuilder: (context, index) => ToolCard(
                        tool: tools[index],
                        isFavorite: false,
                        onFavoriteToggle: () {},
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
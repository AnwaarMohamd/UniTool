// lib/features/tools/presentation/screens/browse_all_tools_screen.dart
import 'package:flutter/material.dart';
import 'package:unitool_app/core/theme/app_color.dart';
import 'package:unitool_app/core/theme/app_spacing.dart';
import 'package:unitool_app/features/tools/data/models/tool_model.dart';
import 'package:unitool_app/features/tools/presentation/widgets/tool_card.dart';

class BrowseAllToolsScreen extends StatelessWidget {
  const BrowseAllToolsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text("Browse All Tools", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 22)),
        elevation: 0,
        backgroundColor: Colors.transparent,
      ),
      body: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Search Input field component
            TextField(
              decoration: InputDecoration(
                hintText: "Search for equipment, kits...",
                prefixIcon: const Icon(Icons.search, color: Colors.grey),
                fillColor: Colors.white,
                filled: true,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
            AppSpacing.verticalS20,
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  "${mockTools.length} tools available", 
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: AppColors.text)
                ),
                IconButton(
                  icon: const Icon(Icons.tune, color: AppColors.primary),
                  onPressed: () {}, // Optional filter sheet action trigger
                )
              ],
            ),
            AppSpacing.verticalS12,
            Expanded(
              child: GridView.builder(
                padding: const EdgeInsets.only(bottom: 90), // Added spacing clearance for the Docked FAB
                physics: const BouncingScrollPhysics(),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  childAspectRatio: 0.76,
                  crossAxisSpacing: 16,
                  mainAxisSpacing: 16,
                ),
                itemCount: mockTools.length,
                itemBuilder: (context, index) => ToolCard(tool: mockTools[index]),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
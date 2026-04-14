import 'package:flutter/material.dart';
import 'package:unitool_app/core/theme/app_color.dart';
import 'package:unitool_app/core/theme/app_spacing.dart';
import 'package:unitool_app/core/theme/app_text_styles.dart';
import 'package:unitool_app/features/tools/data/models/tool_model.dart';
import 'package:unitool_app/features/tools/presentation/widgets/home_header.dart';
import 'package:unitool_app/features/tools/presentation/widgets/tool_card.dart';
import 'package:unitool_app/shared/widgets/bottom_nav_bar.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      floatingActionButton: FloatingActionButton(
        onPressed: () {},
        backgroundColor: AppColors.primary,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: const Icon(Icons.add, color: Colors.white, size: 30),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
      bottomNavigationBar: CustomBottomNavBar(currentIndex: 0, onTap: (i){}),
      body: SingleChildScrollView(
        child: Column(
          children: [
            const HomeHeader(),
            
            // قسم "Near You" أو الـ Grid اللي في الصور
            Padding(
              padding: const EdgeInsets.all(AppSpacing.s24),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text("Popular Tools", style: AppTextStyles.heading2),
                      const Text("View All", style: TextStyle(color: AppColors.primary)),
                    ],
                  ),
                  AppSpacing.verticalS16,
                  // الـ GridView للـ Tools
                  GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      childAspectRatio: 0.75,
                      crossAxisSpacing: 15,
                      mainAxisSpacing: 15,
                    ),
                    itemCount: mockTools.length,
                    itemBuilder: (context, index) => ToolCard(tool: mockTools[index]),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
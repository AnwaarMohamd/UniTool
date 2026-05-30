import 'package:flutter/material.dart';
import 'package:unitool_app/features/home/data/models/home_tool_model.dart';
import 'package:unitool_app/features/product_datails/ui/widgets/bottom_bar_widget.dart';
import 'package:unitool_app/features/product_datails/ui/widgets/category_rating_widget.dart';
import 'package:unitool_app/features/product_datails/ui/widgets/description_widget.dart';
import 'package:unitool_app/features/product_datails/ui/widgets/floating_back_button.dart';
import 'package:unitool_app/features/product_datails/ui/widgets/image_header_widget.dart';
import 'package:unitool_app/features/product_datails/ui/widgets/info_scroll_widget.dart';
import 'package:unitool_app/features/product_datails/ui/widgets/owner_info_widget.dart';
import 'package:unitool_app/features/product_datails/ui/widgets/price_widget.dart';
import 'package:unitool_app/features/product_datails/ui/widgets/title_widget.dart';

class ProductDetailsScreen extends StatelessWidget {
  final ToolModel tool;
  final String? heroTag;

  const ProductDetailsScreen({super.key, required this.tool, this.heroTag});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Stack(
        children: [
          CustomScrollView(
            physics: const BouncingScrollPhysics(),
            slivers: [
              ImageHeaderWidget(tool: tool, heroTag: heroTag),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      CategoryRatingWidget(tool: tool),
                      const SizedBox(height: 16),
                      TitleWidget(tool: tool),
                      const SizedBox(height: 10),
                      PriceWidget(tool: tool),
                      const SizedBox(height: 24),
                      InfoScrollWidget(tool: tool),
                      const SizedBox(height: 32),
                      DescriptionWidget(tool: tool),
                      const SizedBox(height: 32),
                      OwnerInfoWidget(tool: tool),
                      const SizedBox(height: 140),
                    ],
                  ),
                ),
              ),
            ],
          ),

          FloatingBackButton(),
          BottomBarWidget(tool: tool),
        ],
      ),
    );
  }
}

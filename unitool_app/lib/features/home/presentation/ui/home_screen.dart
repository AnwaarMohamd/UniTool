// lib/features/home/ui/home_screen.dart

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unitool_app/core/theme/app_color.dart';
import 'package:unitool_app/core/theme/app_text_styles.dart';
import 'package:unitool_app/features/home/data/repos/home_repository.dart';
import 'package:unitool_app/features/home/presentation/cubit/home_cubit.dart';
import 'package:unitool_app/features/home/presentation/cubit/home_state.dart';
import 'package:unitool_app/features/home/presentation/widgets/category_selector.dart';
import 'package:unitool_app/features/home/presentation/widgets/recommended_banner.dart';
import 'package:unitool_app/features/home/presentation/widgets/popular_tools_section.dart';
import 'package:unitool_app/features/home/presentation/widgets/near_you_section.dart';
import 'package:unitool_app/features/home/presentation/widgets/campus_location_card.dart';
import 'package:unitool_app/features/tools/presentation/widgets/home_header.dart';

class HomeScreen extends StatelessWidget {
  // إضافة الـ Callback لحل مشكلة إيرور الـ Navigation Shell
  final VoidCallback onViewAllPressed;

  const HomeScreen({super.key, required this.onViewAllPressed});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => HomeCubit(HomeRepository())..loadHomeContent(),
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: BlocBuilder<HomeCubit, HomeState>(
          builder: (context, state) {
            if (state is HomeLoading) {
              return const Center(
                child: CircularProgressIndicator(color: AppColors.primary),
              );
            }

            if (state is HomeError) {
              return Center(
                child: Text(
                  "Error: ${state.message}",
                  style: const TextStyle(color: Colors.red),
                ),
              );
            }

            if (state is HomeLoaded) {
              return ScrollConfiguration(
                behavior: const ScrollBehavior().copyWith(scrollbars: false),
                child: ListView(
                  padding: EdgeInsets.zero,
                  children: [
                    const HomeHeader(),

                    // 1. عنوان قسم الفئات مع ربطه بـ Callback لتغيير التاب لصفحة البحث
                    Padding(
                      padding: const EdgeInsets.only(
                        top: 20,
                        left: 24,
                        right: 24,
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text("Categories", style: AppTextStyles.heading2),
                          TextButton(
                            onPressed: onViewAllPressed,
                            child: const Text(
                              "See all",
                              style: TextStyle(
                                color: AppColors.primary,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),

                    // 2. قائمة الفئات الأفقية المنفصلة
                    CategorySelector(
                      selectedCategory: state.selectedCategory,
                      onCategorySelected: (category) {
                        context.read<HomeCubit>().filterByCategory(category);
                      },
                    ),

                    // 3. بانر التوصيات الذكية
                    const RecommendedBanner(),

                    // 4. قسم الأدوات الشائعة (يمرر له الأدوات المصفاة والـ Callback)
                    PopularToolsSection(
                      tools: state.filteredTools,
                      onViewAllPressed: onViewAllPressed,
                    ),

                    // 5. قسم الأدوات القريبة منك
                    NearYouSection(tools: state.filteredTools),

                    // 6. بطاقة الحرم الجامعي والموقع بالأسفل
                    const CampusLocationCard(),

                    const SizedBox(
                      height: 80,
                    ), // مسافة أمان لعدم التداخل مع الـ Bottom NavBar
                  ],
                ),
              );
            }
            return const SizedBox();
          },
        ),
      ),
    );
  }
}

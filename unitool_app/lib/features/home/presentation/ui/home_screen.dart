import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unitool_app/core/theme/app_color.dart';
import 'package:unitool_app/features/favorites/presentation/cubit/favorites_cubit.dart';
import 'package:unitool_app/features/favorites/presentation/cubit/favorites_state.dart';
import 'package:unitool_app/features/home/data/models/home_tool_model.dart'; // تم إضافة استيراد الموديل هنا
import 'package:unitool_app/features/home/presentation/cubit/home_cubit.dart';
import 'package:unitool_app/features/home/presentation/cubit/home_state.dart';
import 'package:unitool_app/features/home/presentation/widgets/category_selector.dart';
import 'package:unitool_app/features/home/presentation/widgets/home_filter_sheet.dart';
import 'package:unitool_app/features/home/presentation/widgets/share_hub_banner.dart';
import 'package:unitool_app/features/home/presentation/widgets/recently_added_section.dart';
import 'package:unitool_app/features/home/presentation/widgets/campus_location_card.dart';
import 'package:unitool_app/features/home/presentation/widgets/home_shimmer_loading.dart';
import 'package:unitool_app/features/home/presentation/widgets/premium_home_header.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key, this.onBrowseTap});

  // تغيير النوع هنا لكي يستقبل القائمة المفلترة عند الضغط على View All
  final ValueChanged<List<ToolModel>>? onBrowseTap;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: BlocBuilder<HomeCubit, HomeState>(
        builder: (context, state) {
          if (state is HomeLoading) {
            return const HomeShimmerLoading();
          }

          if (state is HomeError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.error_outline, color: Colors.red, size: 48),
                    const SizedBox(height: 16),
                    Text(
                      'Error: ${state.message}',
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 16),
                    ElevatedButton(
                      onPressed: () =>
                          context.read<HomeCubit>().loadHomeContent(),
                      child: const Text('Retry'),
                    ),
                  ],
                ),
              ),
            );
          }

          if (state is HomeLoaded) {
            return ScrollConfiguration(
              behavior: const ScrollBehavior().copyWith(scrollbars: false),
              child: SafeArea(
                child: RefreshIndicator(
                  onRefresh: () => context.read<HomeCubit>().loadHomeContent(),
                  child: ListView(
                    padding: EdgeInsets.zero,
                    children: [
                      PremiumHomeHeader(
                        onSearchChanged: (value) {
                          context.read<HomeCubit>().updateFilters(
                            searchTxt: value,
                          );
                        },
                        onFilterTap: () => showHomeFilterSheet(context, state),
                        onNotificationsTap: () {
                          Navigator.pushNamed(context, '/notifications');
                        },
                      ),
                      const SizedBox(height: 8),
                      CategorySelector(
                        selectedCategory: state.selectedCategories.isEmpty
                            ? null
                            : state.selectedCategories.first,
                        categories: state.categories,
                        onCategorySelected: (category) {
                          if (category == null || category == 'All') {
                            // Show all items by clearing category filter
                            context.read<HomeCubit>().updateFilters(
                              categories: {},
                            );
                          } else {
                            final current = state.selectedCategories;
                            if (current.contains(category)) {
                              // Deselect: return to All (clear filter)
                              context.read<HomeCubit>().updateFilters(
                                categories: {},
                              );
                            } else {
                              // Select the category
                              context.read<HomeCubit>().updateFilters(
                                categories: {category},
                              );
                            }
                          }
                        },
                      ),
                      ShareHubBanner(faculty: state.userFaculty),
                      
                      // Section 1: Available For Rent
                      BlocBuilder<FavoritesCubit, FavoritesState>(
                        builder: (context, favoritesState) {
                          final favoriteIds = favoritesState is FavoritesLoaded
                              ? favoritesState.favoriteIds
                              : context.read<FavoritesCubit>().favoriteIds;

                          return RecentlyAddedSection(
                            title: 'Available For Rent',
                            emptyMessage:
                                'No rental listings match your search',
                            tools: state.rentalTools,
                            favoriteIds: favoriteIds,
                            onFavToggle: (id) {
                              context.read<FavoritesCubit>().toggleFavorite(id);
                            },
                            // استدعاء الـ callback وتمرير الأدوات المفلترة
                            onViewAllPressed: () =>
                                onBrowseTap?.call(state.filteredTools),
                          );
                        },
                      ),
                      
                      // Section 2: Available For Purchase
                      BlocBuilder<FavoritesCubit, FavoritesState>(
                        builder: (context, favoritesState) {
                          final favoriteIds = favoritesState is FavoritesLoaded
                              ? favoritesState.favoriteIds
                              : context.read<FavoritesCubit>().favoriteIds;

                          return RecentlyAddedSection(
                            title: 'Available For Purchase',
                            emptyMessage: 'No sale listings match your search',
                            tools: state.saleTools,
                            favoriteIds: favoriteIds,
                            onFavToggle: (id) {
                              context.read<FavoritesCubit>().toggleFavorite(id);
                            },
                            // استدعاء الـ callback وتمرير الأدوات المفلترة
                            onViewAllPressed: () =>
                                onBrowseTap?.call(state.filteredTools),
                          );
                        },
                      ),
                      const CampusLocationCard(),
                      const SizedBox(height: 120),
                    ],
                  ),
                ),
              ),
            );
          }
          return const SizedBox();
        },
      ),
    );
  }
}
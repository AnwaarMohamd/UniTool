// lib/features/profile/presentation/screens/profile_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:remixicon/remixicon.dart';
import 'package:unitool_app/core/helpers/success_dialog.dart';
import 'package:unitool_app/core/theme/app_color.dart';
import 'package:unitool_app/features/favorites/presentation/cubit/favorites_cubit.dart';
import 'package:unitool_app/features/favorites/presentation/cubit/favorites_state.dart';
import 'package:unitool_app/features/home/data/models/home_tool_model.dart';
import 'package:unitool_app/features/home/presentation/cubit/home_cubit.dart';
import 'package:unitool_app/features/home/presentation/cubit/home_state.dart';
import 'package:unitool_app/features/profile/data/repos/profile_repository.dart';
import 'package:unitool_app/features/profile/presentation/cubit/profile_cubit.dart';
import 'package:unitool_app/features/profile/presentation/cubit/profile_state.dart';
import 'package:unitool_app/features/profile/presentation/widgets/profile_favorites_section.dart';
import 'package:unitool_app/features/profile/presentation/widgets/profile_header_card.dart';
import 'package:unitool_app/features/profile/presentation/widgets/profile_shimmer_loading.dart';
import 'package:unitool_app/features/profile/presentation/widgets/profile_stats_dashboard.dart';
import 'package:unitool_app/features/profile/presentation/widgets/profile_option_tile.dart';
import 'edit_profile_screen.dart';
import 'account_security_screen.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => ProfileCubit(ProfileRepository())..loadUserProfile(),
      child: Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(
          title: const Text(
            "My Profile",
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 24),
          ),
          centerTitle: true,
          elevation: 0,
          backgroundColor: Colors.transparent,
          foregroundColor: Colors.black87,
        ),
        body: BlocListener<ProfileCubit, ProfileState>(
          listener: (context, state) {
            if (state is ProfileActionSuccess) {
              showSuccessDialog(
                context,
                title: "تم بنجاح",
                message: state.message,
              );
            }
          },
          child: BlocBuilder<ProfileCubit, ProfileState>(
            builder: (context, profileState) {
              if (profileState is ProfileLoading) {
                return const ProfileShimmerLoading();
              }

              if (profileState is ProfileLoaded) {
                final profile = profileState.profile;

                // Listen to HomeCubit changes using BlocBuilder
                return BlocBuilder<FavoritesCubit, FavoritesState>(
                  builder: (context, favoritesState) {
                    List<String> favoriteIds = [];
                    List<ToolModel> allTools = [];

                    final homeState = context.watch<HomeCubit>().state;
                    if (favoritesState is FavoritesLoaded) {
                      favoriteIds = favoritesState.favoriteIds;
                    } else {
                      favoriteIds = context.read<FavoritesCubit>().favoriteIds;
                    }

                    if (homeState is HomeLoaded) {
                      allTools = homeState.allTools;
                    }

                    final favoriteTools = allTools
                        .where((tool) => favoriteIds.contains(tool.id))
                        .toList();

                    return SingleChildScrollView(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 12,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Modern Profile Header
                          ProfileHeaderCard(
                            name: profile.fullName,
                            faculty: profile.faculty,
                            university: profile.university,
                            avatarUrl: profileState.avatarUrl,
                            onImageSelected: (imageFile) => context
                                .read<ProfileCubit>()
                                .updateProfileAvatar(imageFile),
                            onEditPressed: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => BlocProvider.value(
                                    value: context.read<ProfileCubit>(),
                                    child: EditProfileScreen(profile: profile),
                                  ),
                                ),
                              );
                            },
                          ),

                          const SizedBox(height: 32),

                          // Modern Stats Section
                          ProfileStatsDashboard(
                            itemsListed: profile.itemsListed,
                            activeRentals: profile.activeRentals,
                            totalEarnings: profile.totalEarnings,
                            totalSpent: profile.totalSpent,
                          ),

                          const SizedBox(height: 36),

                          // Favorites Section with Modern Header
                          Container(
                            margin: const EdgeInsets.only(bottom: 16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Container(
                                      width: 5,
                                      height: 28,
                                      decoration: BoxDecoration(
                                        color: Colors.cyan,
                                        borderRadius: BorderRadius.circular(
                                          2.5,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    const Text(
                                      "Favorites",
                                      style: TextStyle(
                                        fontSize: 20,
                                        fontWeight: FontWeight.bold,
                                        color: Colors.black87,
                                      ),
                                    ),
                                    const Spacer(),
                                    if (favoriteTools.isNotEmpty)
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 10,
                                          vertical: 4,
                                        ),
                                        decoration: BoxDecoration(
                                          color: Colors.cyan.withValues(
                                            alpha: 0.1,
                                          ),
                                          borderRadius: BorderRadius.circular(
                                            12,
                                          ),
                                        ),
                                        child: Text(
                                          "${favoriteTools.length}",
                                          style: const TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.bold,
                                            color: Colors.cyan,
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                                const SizedBox(height: 16),
                                ProfileFavoritesSection(
                                  favoriteTools: favoriteTools,
                                ),
                              ],
                            ),
                          ),

                          const SizedBox(height: 36),

                          // Account Settings Section with Modern Header
                          Row(
                            children: [
                              Container(
                                width: 5,
                                height: 28,
                                decoration: BoxDecoration(
                                  color: Colors.cyan,
                                  borderRadius: BorderRadius.circular(2.5),
                                ),
                              ),
                              const SizedBox(width: 12),
                              const Text(
                                "Account Settings",
                                style: TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.black87,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),

                          // Settings Options with Modern Design
                          ProfileOptionTile(
                            icon: Remix.history_line,
                            title: "My History & Activity",
                            onTap: () {},
                          ),
                          ProfileOptionTile(
                            icon: Remix.shield_keyhole_line,
                            title: "Account Security & Password",
                            onTap: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => const AccountSecurityScreen(),
                              ),
                            ),
                          ),
                          ProfileOptionTile(
                            icon: Remix.logout_box_line,
                            title: "Logout",
                            iconColor: Colors.red,
                            onTap: () async {
                              await context.read<ProfileCubit>().logout();
                              if (context.mounted) {
                                Navigator.pushNamedAndRemoveUntil(
                                  context,
                                  '/login',
                                  (route) => false,
                                );
                              }
                            },
                          ),

                          const SizedBox(height: 40),
                        ],
                      ),
                    );
                  },
                );
              }

              if (profileState is ProfileError) {
                return Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(
                        Icons.error_outline,
                        color: Colors.red,
                        size: 48,
                      ),
                      const SizedBox(height: 16),
                      Text("Error: ${profileState.message}"),
                    ],
                  ),
                );
              }

              return const SizedBox();
            },
          ),
        ),
      ),
    );
  }
}

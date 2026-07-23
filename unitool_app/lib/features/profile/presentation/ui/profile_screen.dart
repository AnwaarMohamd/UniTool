// lib/features/profile/presentation/screens/profile_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:remixicon/remixicon.dart';
import 'package:unitool_app/core/helpers/error_dialog.dart';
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
import 'package:unitool_app/features/profile/presentation/widgets/profile_option_tile.dart';
import 'package:unitool_app/features/profile/presentation/widgets/profile_shimmer_loading.dart';
import 'package:unitool_app/features/profile/presentation/widgets/profile_stats_dashboard.dart';
import 'package:unitool_app/shared/widgets/premium_page_header.dart';
import 'account_security_screen.dart';
import 'edit_profile_screen.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) {
        final cubit = ProfileCubit(ProfileRepository())..loadUserProfile();
        ProfileCubit.onDashboardChanged = cubit.loadUserProfile;
        return cubit;
      },
      child: SafeArea(
        child: Scaffold(
          backgroundColor: AppColors.background,
          // appBar: const PremiumPageHeader(
          //   automaticallyImplyLeading: false,
          //   title: 'My Profile',
          //   subtitle: 'Your campus identity and account.',
          //   icon: Remix.user_3_line,
          // ),
          body: BlocListener<ProfileCubit, ProfileState>(
            listener: (context, state) {
              if (state is ProfileActionSuccess) {
                showSuccessDialog(
                  context,
                  title: 'Profile Updated',
                  message: state.message,
                  buttonText: 'OK',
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
                  return BlocBuilder<FavoritesCubit, FavoritesState>(
                    builder: (context, favoritesState) {
                      final homeState = context.watch<HomeCubit>().state;
                      final favoriteIds = favoritesState is FavoritesLoaded
                          ? favoritesState.favoriteIds
                          : context.read<FavoritesCubit>().favoriteIds;
                      final allTools = homeState is HomeLoaded
                          ? homeState.allTools
                          : <ToolModel>[];
                      final favoriteTools = allTools
                          .where((tool) => favoriteIds.contains(tool.id))
                          .toList();
        
                      return LayoutBuilder(
                        builder: (context, constraints) {
                          final horizontalPadding = constraints.maxWidth < 380
                              ? 14.0
                              : 20.0;
        
                          return SingleChildScrollView(
                            padding: EdgeInsets.fromLTRB(
                              horizontalPadding,
                              12,
                              horizontalPadding,
                              40,
                            ),
                            child: Center(
                              child: ConstrainedBox(
                                constraints: const BoxConstraints(maxWidth: 980),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    ProfileHeaderCard(
                                      name: profile.fullName,
                                      faculty: profile.faculty,
                                      university: profile.university,
                                      avatarUrl: profile.avatarUrl,
                                      onImageSelected: (imageFile) => context
                                          .read<ProfileCubit>()
                                          .updateProfileAvatar(imageFile),
                                      onEditPressed: () {
                                        Navigator.push(
                                          context,
                                          MaterialPageRoute(
                                            builder: (_) => BlocProvider.value(
                                              value: context.read<ProfileCubit>(),
                                              child: EditProfileScreen(
                                                profile: profile,
                                              ),
                                            ),
                                          ),
                                        );
                                      },
                                    ),
                                    const SizedBox(height: 30),
                                    const _ProfileSectionHeader(
                                      icon: Remix.dashboard_3_line,
                                      title: 'Student Dashboard',
                                    ),
                                    const SizedBox(height: 14),
                                    ProfileStatsDashboard(
                                      itemsListed: profile.itemsListed,
                                      activeRentals: profile.activeRentals,
                                      totalEarnings: profile.totalEarnings,
                                      totalSpent: profile.totalSpent,
                                    ),
                                    const SizedBox(height: 32),
                                    _ProfileSectionHeader(
                                      icon: Remix.heart_3_line,
                                      title: 'Favorites',
                                      count: favoriteTools.length,
                                    ),
                                    const SizedBox(height: 14),
                                    ProfileFavoritesSection(
                                      favoriteTools: favoriteTools,
                                    ),
                                    const SizedBox(height: 32),
                                    const _ProfileSectionHeader(
                                      icon: Remix.settings_3_line,
                                      title: 'Account Settings',
                                    ),
                                    const SizedBox(height: 14),
                                    ProfileOptionTile(
                                      icon: Remix.shield_keyhole_line,
                                      title: 'Account Security & Password',
                                      onTap: () => Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                          builder: (_) => BlocProvider.value(
                                            value: context.read<ProfileCubit>(),
                                            child: const AccountSecurityScreen(),
                                          ),
                                        ),
                                      ),
                                    ),
                                    ProfileOptionTile(
                                      icon: Remix.logout_box_line,
                                      title: 'Logout',
                                      iconColor: Colors.red,
                                      onTap: () async {
                                        final confirmed = await showDialog<bool>(
                                          context: context,
                                          builder: (ctx) => AlertDialog(
                                            shape: RoundedRectangleBorder(
                                              borderRadius: BorderRadius.circular(
                                                20,
                                              ),
                                            ),
                                            title: const Text('Sign Out'),
                                            content: const Text(
                                              'Are you sure you want to sign out?',
                                            ),
                                            actions: [
                                              TextButton(
                                                onPressed: () =>
                                                    Navigator.pop(ctx, false),
                                                child: const Text('Cancel'),
                                              ),
                                              TextButton(
                                                onPressed: () =>
                                                    Navigator.pop(ctx, true),
                                                child: const Text('Sign Out'),
                                              ),
                                            ],
                                          ),
                                        );
                                        if (confirmed != true ||
                                            !context.mounted) {
                                          return;
                                        }
                                        try {
                                          await context
                                              .read<ProfileCubit>()
                                              .logout();
                                          if (!context.mounted) return;
                                          Navigator.pushNamedAndRemoveUntil(
                                            context,
                                            '/login',
                                            (route) => false,
                                          );
                                        } catch (error) {
                                          if (!context.mounted) return;
                                          showErrorDialog(
                                            context,
                                            title: 'Logout Failed',
                                            message: error
                                                .toString()
                                                .replaceFirst('Exception: ', ''),
                                          );
                                        }
                                      },
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          );
                        },
                      );
                    },
                  );
                }
        
                if (profileState is ProfileError) {
                  return _ProfileErrorState(message: profileState.message);
                }
        
                return const SizedBox();
              },
            ),
          ),
        ),
      ),
    );
  }
}

class _ProfileSectionHeader extends StatelessWidget {
  const _ProfileSectionHeader({
    required this.icon,
    required this.title,
    this.count,
  });

  final IconData icon;
  final String title;
  final int? count;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          height: 38,
          width: 38,
          decoration: BoxDecoration(
            color: AppColors.primary.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Icon(icon, color: AppColors.primary, size: 19),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            title,
            style: const TextStyle(
              color: AppColors.text,
              fontSize: 20,
              fontWeight: FontWeight.w900,
            ),
          ),
        ),
        if (count != null && count! > 0)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: AppColors.accent.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(
              count.toString(),
              style: const TextStyle(
                color: AppColors.secondary,
                fontSize: 12,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
      ],
    );
  }
}

class _ProfileErrorState extends StatelessWidget {
  const _ProfileErrorState({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              height: 78,
              width: 78,
              decoration: BoxDecoration(
                color: AppColors.error.withValues(alpha: 0.12),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Remix.error_warning_line,
                color: AppColors.error,
                size: 34,
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Could not load profile',
              style: TextStyle(
                color: AppColors.text,
                fontSize: 18,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              message,
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey.shade600, height: 1.4),
            ),
          ],
        ),
      ),
    );
  }
}

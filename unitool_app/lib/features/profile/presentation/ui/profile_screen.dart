// lib/features/profile/presentation/screens/profile_screen.dart

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unitool_app/core/helpers/success_dialog.dart';
import 'package:unitool_app/features/profile/data/repos/profile_repository.dart';
import 'package:unitool_app/features/profile/presentation/cubit/profile_cubit.dart';
import 'package:unitool_app/features/profile/presentation/cubit/profile_state.dart';
import 'package:unitool_app/features/profile/presentation/widgets/profile_header_card.dart';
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
        backgroundColor: const Color(0xFFF8F9FA), // خلفية ناعمة وشيك تبرز الكروت
        appBar: AppBar(
          title: const Text("My Profile", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 22)),
          centerTitle: true,
          elevation: 0,
          backgroundColor: Colors.transparent,
        ),
        body: BlocListener<ProfileCubit, ProfileState>(
  listener: (context, state) {
    if (state is ProfileActionSuccess) {
      showSuccessDialog(
        context,
        title: "Profile Updated",
        message: state.message,
      );
    }
  },
  child: BlocBuilder<ProfileCubit, ProfileState>(
    builder: (context, state) {
      if (state is ProfileLoading) {
        return const Center(
          child: CircularProgressIndicator(),
        );
      }

      if (state is ProfileLoaded) {
        final profile = state.profile;

        return SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ProfileHeaderCard(
                name: profile.fullName,
                faculty: profile.faculty,
                university: profile.university,
                avatarUrl: state.avatarUrl,
                onImageSelected: (imageFile) {
                  context
                      .read<ProfileCubit>()
                      .updateProfileAvatar(imageFile);
                },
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

              const SizedBox(height: 24),

              const Text(
                "Activity Dashboard",
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                  color: Colors.black87,
                ),
              ),

              const SizedBox(height: 12),

              ProfileStatsDashboard(
                itemsListed: profile.itemsListed,
                activeRentals: profile.activeRentals,
                totalEarnings: profile.totalEarnings,
                totalSpent: profile.totalSpent,
              ),

              const SizedBox(height: 28),

              const Text(
                "Account Settings",
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                  color: Colors.black87,
                ),
              ),

              const SizedBox(height: 12),

              ProfileOptionTile(
                icon: Icons.history_edu,
                title: "My History & Activity",
                onTap: () {},
              ),

              ProfileOptionTile(
                icon: Icons.security,
                title: "Account Security & Password",
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => BlocProvider.value(
                        value: context.read<ProfileCubit>(),
                        child: const AccountSecurityScreen(),
                      ),
                    ),
                  );
                },
              ),

              ProfileOptionTile(
                icon: Icons.logout,
                title: "Logout",
                iconColor: Colors.redAccent,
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
            ],
          ),
        );
      }

      if (state is ProfileError) {
        return Center(
          child: Text(state.message),
        );
      }

      return const SizedBox();
    },
  ),
)));
  }
} 

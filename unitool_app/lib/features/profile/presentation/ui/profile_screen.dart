// lib/features/profile/presentation/screens/profile_screen.dart

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unitool_app/core/theme/app_color.dart';
import 'package:unitool_app/features/profile/data/repos/profile_repository.dart';
import 'package:unitool_app/features/profile/presentation/cubit/profile_cubit.dart';
import 'package:unitool_app/features/profile/presentation/cubit/profile_state.dart';
import 'package:unitool_app/features/profile/presentation/widgets/profile_header_info.dart';
import 'package:unitool_app/features/profile/presentation/widgets/profile_option_tile.dart';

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
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 22),
          ),
          elevation: 0,
          backgroundColor: Colors.transparent,
        ),
        body: BlocBuilder<ProfileCubit, ProfileState>(
          builder: (context, state) {
            if (state is ProfileLoading) {
              return const Center(
                child: CircularProgressIndicator(color: AppColors.primary),
              );
            } 
            
            if (state is ProfileError) {
              return Center(
                child: Text(
                  "Error: ${state.message}",
                  style: const TextStyle(color: Colors.red),
                ),
              );
            } 
            
            if (state is ProfileLoaded) {
              final profile = state.profile;

              return RefreshIndicator(
                onRefresh: () => context.read<ProfileCubit>().loadUserProfile(),
                child: SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    children: [
                      // جزء عرض صورة وتفاصيل المستخدم المجمعة (Widget المفصول)
                      ProfileHeaderInfo(
                        name: profile.fullName,
                        email: profile.email,
                        faculty: profile.faculty,
                        university: profile.university,
                        avatarUrl: state.avatarUrl,
                      ),
                      
                      const SizedBox(height: 32),

                      // قائمة خيارات التحكم والبروفايل المخصصة والمعاد بناؤها بملفات منفصلة
                      ProfileOptionTile(
                        icon: Icons.history,
                        title: "My Borrows & Rentals",
                        onTap: () {},
                      ),
                      ProfileOptionTile(
                        icon: Icons.construction,
                        title: "My Listed Tools",
                        onTap: () {},
                      ),
                      ProfileOptionTile(
                        icon: Icons.settings,
                        title: "Settings & Preferences",
                        onTap: () {},
                      ),

                      const SizedBox(height: 24),
                      
                      // زر تسجيل الخروج التفاعلي والنظيف
                      ListTile(
                        leading: const Icon(Icons.logout, color: Colors.redAccent),
                        title: const Text(
                          "Logout",
                          style: TextStyle(
                            color: Colors.redAccent,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        onTap: () async {
                          await context.read<ProfileCubit>().logout();
                          
                          // توجيه المستخدم بشكل فوري وآمن خارج شاشات التطبيق لصفحة تسجيل الدخول
                          if (context.mounted) {
                            Navigator.pushNamedAndRemoveUntil(context, '/login', (route) => false);
                          }
                        },
                      ),
                    ],
                  ),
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
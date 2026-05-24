// lib/features/profile/presentation/widgets/profile_header_card.dart

import 'dart:io';
import 'package:flutter/material.dart';
import 'package:unitool_app/core/services/image_picker_service.dart';
import 'package:unitool_app/core/theme/app_color.dart';

class ProfileHeaderCard extends StatelessWidget {
  final String name;
  final String faculty;
  final String university;
  final String? avatarUrl;
  final VoidCallback onEditPressed;
  final Function(File) onImageSelected;

  const ProfileHeaderCard({
    super.key,
    required this.name,
    required this.faculty,
    required this.university,
    this.avatarUrl,
    required this.onEditPressed,
    required this.onImageSelected,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [AppColors.primary, AppColors.primary.withAlpha(190)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(color: AppColors.primary.withOpacity(0.25), blurRadius: 12, offset: const Offset(0, 6))
        ],
      ),
      child: Row(
        children: [
          GestureDetector(
            onTap: () async {
              final File? image = await ImagePickerHelper.pickImage();
              if (image != null) {
                onImageSelected(image);
              }
            },
            child: Stack(
              children: [
                CircleAvatar(
                  radius: 42,
                  backgroundColor: Colors.white24,
                  backgroundImage: avatarUrl != null ? NetworkImage(avatarUrl!) : null,
                  child: avatarUrl == null
                      ? const Icon(Icons.person, size: 42, color: Colors.white)
                      : null,
                ),
                Positioned(
                  bottom: 0,
                  right: 0,
                  child: Container(
                    padding: const EdgeInsets.all(5),
                    decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                    child: const Icon(Icons.camera_alt_rounded, size: 14, color: AppColors.primary),
                  ),
                )
              ],
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 19, color: Colors.white),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                Text(university, style: const TextStyle(color: Colors.white70, fontSize: 13)),
                Text(faculty, style: const TextStyle(color: Colors.white60, fontSize: 12)),
              ],
            ),
          ),
          IconButton(
            onPressed: onEditPressed,
            icon: const Icon(Icons.edit_note_rounded, color: Colors.white, size: 30),
          )
        ],
      ),
    );
  }
}
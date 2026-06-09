// lib/features/profile/presentation/screens/edit_profile_screen.dart

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:remixicon/remixicon.dart';
import 'package:unitool_app/core/helpers/error_dialog.dart';
import 'package:unitool_app/core/helpers/success_dialog.dart';
import 'package:unitool_app/core/theme/app_color.dart';
import 'package:unitool_app/features/profile/data/models/user_profile_model.dart';
import 'package:unitool_app/features/profile/presentation/cubit/profile_cubit.dart';
import 'package:unitool_app/features/profile/presentation/cubit/profile_state.dart';

class EditProfileScreen extends StatefulWidget {
  final UserProfileModel profile;
  const EditProfileScreen({super.key, required this.profile});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  late TextEditingController _nameController;
  String? _selectedUniversity;
  String? _selectedFaculty;

  // القوائم الثابتة المطابقة تماماً لشاشات الـ Sign Up في تطبيقك
  final List<String> _universities = [
    "Cairo University",
    "Ain Shams University",
    "Alexandria University",
    "Helwan University",
    "Mansoura University",
  ];

  final List<String> _faculties = [
    "Faculty of Engineering",
    "Faculty of Computers and Artificial Intelligence",
    "Faculty of Science",
    "Faculty of Commerce",
    "Faculty of Medicine",
  ];

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.profile.fullName);

    // التأكد من أن القيمة الحالية مطابقة للقائمة أو تعيين القيمة الافتراضية المناسبة
    _selectedUniversity = _universities.contains(widget.profile.university)
        ? widget.profile.university
        : _universities.first;
    _selectedFaculty = _faculties.contains(widget.profile.faculty)
        ? widget.profile.faculty
        : _faculties.first;
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          "Edit Information",
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
        ),
        centerTitle: true,
      ),
      body: BlocListener<ProfileCubit, ProfileState>(
        listener: (context, state) {
          if (state is ProfileActionSuccess) {
            // استدعاء الـ Custom Success Dialog الخاص بك بدلاً من الـ SnackBar السيء
            showSuccessDialog(
              context,
              title: "Success",
              message: state.message,
              buttonText: "Continue",
              onPressed: () => Navigator.pop(context),
            );
          } else if (state is ProfileError) {
            // استدعاء الـ Custom Error Dialog الخاص بكِ لمعالجة أخطاء النظام فورا
            showErrorDialog(
              context,
              title: "Update Failed",
              message: state.message,
            );
          }
        },
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                "Full Name",
                style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _nameController,
                decoration: InputDecoration(
                  prefixIcon: const Icon(
                    Remix.user_line,
                    color: AppColors.primary,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: BorderSide(color: Colors.grey.shade300),
                  ),
                ),
              ),
              const SizedBox(height: 20),

              // القائمة المنسدلة للجامعة المأخوذة من الـ Sign Up
              const Text(
                "University",
                style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
              ),
              const SizedBox(height: 8),
              DropdownButtonFormField<String>(
                isExpanded: true,
                initialValue: _selectedUniversity,
                items: _universities
                    .map(
                      (uni) => DropdownMenuItem(
                        value: uni,
                        child: Text(
                          uni,
                          style: const TextStyle(fontSize: 14),
                          overflow: TextOverflow.ellipsis,
                          maxLines: 1,
                        ),
                      ),
                    )
                    .toList(),
                onChanged: (val) => setState(() => _selectedUniversity = val),
                decoration: InputDecoration(
                  prefixIcon: const Icon(
                    Remix.graduation_cap_line,
                    color: AppColors.primary,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: BorderSide(color: Colors.grey.shade300),
                  ),
                ),
              ),
              const SizedBox(height: 20),

              // القائمة المنسدلة للكلية المأخوذة من الـ Sign Up
              const Text(
                "Faculty",
                style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
              ),
              const SizedBox(height: 8),
              // القائمة المنسدلة للكلية بعد حل مشكلة الـ Overflow
              DropdownButtonFormField<String>(
                isExpanded:
                    true, // 1. دي بتجبر القائمة المنسدلة تحترم عرض الشاشة المتاح لها وماتخرجش بره
                initialValue: _selectedFaculty,
                items: _faculties
                    .map(
                      (fac) => DropdownMenuItem(
                        value: fac,
                        child: Text(
                          fac,
                          style: const TextStyle(fontSize: 14),
                          overflow: TextOverflow.ellipsis,
                          maxLines: 1,
                        ),
                      ),
                    )
                    .toList(),
                onChanged: (val) => setState(() => _selectedFaculty = val),
                decoration: InputDecoration(
                  prefixIcon: const Icon(
                    Remix.briefcase_line,
                    color: AppColors.primary,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: BorderSide(color: Colors.grey.shade300),
                  ),
                ),
              ),
              const SizedBox(height: 36),

              // زر الحفظ التفاعلي الفخم
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    elevation: 0,
                  ),
                  onPressed: () {
                    context.read<ProfileCubit>().updateProfileDetails(
                      name: _nameController.text.trim(),
                      university: _selectedUniversity!,
                      faculty: _selectedFaculty!,
                    );
                  },
                  child: const Text(
                    "Save Changes",
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

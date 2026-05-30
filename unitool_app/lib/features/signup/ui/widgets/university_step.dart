import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image_picker/image_picker.dart';
import 'package:unitool_app/core/theme/app_color.dart';
import 'package:unitool_app/core/theme/app_spacing.dart';
import 'package:unitool_app/core/theme/app_text_styles.dart';
import 'package:unitool_app/features/signup/data/universities_data.dart';
import 'package:unitool_app/features/signup/logic/signup_cubit.dart';

class UniversityStep extends StatefulWidget {
  const UniversityStep({super.key});

  @override
  State<UniversityStep> createState() => _UniversityStepState();
}

class _UniversityStepState extends State<UniversityStep> {
  final GlobalKey<FormState> universityFormKey = GlobalKey<FormState>();
  final ImagePicker picker = ImagePicker();

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<SignupCubit>();
    final state = context.watch<SignupCubit>().state;

    final faculties = egyptUniversities[state.university] ?? [];

    return Padding(
      padding: const EdgeInsets.all(24),

      child: Form(
        key: universityFormKey,
        autovalidateMode: AutovalidateMode.onUserInteraction,

        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                "University Information",
                style: AppTextStyles.heading2.copyWith(
                  color: AppColors.secondary,
                ),
              ),

              AppSpacing.verticalS12,

              Text(
                "Complete your academic details to continue.",
                style: AppTextStyles.bodyMedium,
              ),

              AppSpacing.verticalS24,

              /// UNIVERSITY
              Text(
                "University",
                style: AppTextStyles.bodyLarge.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),

              const SizedBox(height: 10),

              DropdownButtonFormField<String>(
                isExpanded: true,
                initialValue:
                    (state.university == null || state.university!.isEmpty)
                    ? null
                    : state.university,
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Please select your university';
                  }
                  return null;
                },

                decoration: InputDecoration(
                  hintText: "Select your university",
                  hintStyle: AppTextStyles.bodyMedium.copyWith(
                    color: AppColors.hint,
                  ),

                  filled: true,
                  fillColor: AppColors.white,

                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 18,
                  ),

                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(18),
                    borderSide: BorderSide(color: AppColors.border),
                  ),

                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(18),
                    borderSide: const BorderSide(
                      color: AppColors.primary,
                      width: 1.5,
                    ),
                  ),
                ),

                icon: const Icon(
                  Icons.keyboard_arrow_down_rounded,
                  color: AppColors.primary,
                ),

                items: egyptUniversities.keys
                    .map(
                      (e) => DropdownMenuItem(
                        value: e,
                        child: Text(
                          e,
                          style: AppTextStyles.bodyLarge,
                          overflow: TextOverflow
                              .ellipsis, // تعديل: لقص النص الطويل للجامعة
                          maxLines: 1,
                        ),
                      ),
                    )
                    .toList(),

                onChanged: (v) {
                  if (v != null) {
                    cubit.updateUniversity(v);
                  }
                },
              ),

              AppSpacing.verticalS24,

              /// FACULTY
              Text(
                "Faculty",
                style: AppTextStyles.bodyLarge.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),

              const SizedBox(height: 10),

              DropdownButtonFormField<String>(
                isExpanded: true,
                initialValue: (state.faculty == null || state.faculty!.isEmpty)
                    ? null
                    : state
                          .faculty, // ملحوظة: الـ Dropdown بيستخدم 'value' لتحديد القيمة الابتدائية
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Please select your faculty';
                  }
                  return null;
                },

                decoration: InputDecoration(
                  hintText: "Select your faculty",

                  hintStyle: AppTextStyles.bodyMedium.copyWith(
                    color: AppColors.hint,
                  ),

                  filled: true,
                  fillColor: AppColors.white,

                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 18,
                  ),

                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(18),
                    borderSide: BorderSide(color: AppColors.border),
                  ),

                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(18),
                    borderSide: const BorderSide(
                      color: AppColors.primary,
                      width: 1.5,
                    ),
                  ),
                ),

                icon: const Icon(
                  Icons.keyboard_arrow_down_rounded,
                  color: AppColors.primary,
                ),

                items: faculties.isEmpty
                    ? []
                    : faculties
                          .map(
                            (e) => DropdownMenuItem(
                              value: e,
                              child: Text(
                                e,
                                style: AppTextStyles.bodyLarge,
                                overflow: TextOverflow
                                    .ellipsis, // تعديل: لقص اسم الكلية بـ (...) لو طويل
                                maxLines:
                                    1, // تعديل: لضمان بقاء النص على سطر واحد
                              ),
                            ),
                          )
                          .toList(),

                onChanged: (v) {
                  if (v != null) {
                    cubit.updateFaculty(v);
                  }
                },
              ),

              AppSpacing.verticalS32,

              /// STUDENT ID TITLE
              Text(
                "Student ID (Karnay)",
                style: AppTextStyles.bodyLarge.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),

              const SizedBox(height: 8),

              Text(
                "Upload a clear image of your university ID.",
                style: AppTextStyles.bodyMedium,
              ),

              AppSpacing.verticalS16,

              /// IMAGE PICKER
              GestureDetector(
                onTap: () async {
                  final image = await picker.pickImage(
                    source: ImageSource.gallery,
                  );

                  if (image != null) {
                    cubit.updateImage(image.path);
                  }
                },

                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 250),

                  height: 220,
                  width: double.infinity,

                  decoration: BoxDecoration(
                    color: AppColors.white,

                    borderRadius: BorderRadius.circular(24),

                    border: Border.all(
                      color: state.idImagePath == null
                          ? AppColors.border
                          : AppColors.primary,
                      width: 1.5,
                    ),

                    boxShadow: [
                      BoxShadow(
                        color: AppColors.primary.withOpacity(0.05),
                        blurRadius: 15,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),

                  child: state.idImagePath == null
                      ? Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Container(
                              height: 70,
                              width: 70,

                              decoration: BoxDecoration(
                                color: AppColors.primary.withOpacity(0.1),
                                shape: BoxShape.circle,
                              ),

                              child: const Icon(
                                Icons.upload_rounded,
                                size: 34,
                                color: AppColors.primary,
                              ),
                            ),

                            const SizedBox(height: 18),

                            Text(
                              "Tap to Upload",
                              style: AppTextStyles.bodyLarge.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),

                            const SizedBox(height: 6),

                            Text(
                              "PNG, JPG or JPEG",
                              style: AppTextStyles.bodyMedium,
                            ),
                          ],
                        )
                      : ClipRRect(
                          borderRadius: BorderRadius.circular(22),

                          child: Stack(
                            fit: StackFit.expand,
                            children: [
                              Image.file(
                                File(state.idImagePath!),
                                fit: BoxFit.cover,
                              ),

                              Positioned(
                                top: 12,
                                right: 12,

                                child: Container(
                                  decoration: BoxDecoration(
                                    color: Colors.black54,
                                    borderRadius: BorderRadius.circular(12),
                                  ),

                                  child: IconButton(
                                    onPressed: () async {
                                      final image = await picker.pickImage(
                                        source: ImageSource.gallery,
                                      );

                                      if (image != null) {
                                        cubit.updateImage(image.path);
                                      }
                                    },

                                    icon: const Icon(
                                      Icons.edit_rounded,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                              ),
                            ],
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

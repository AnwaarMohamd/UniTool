import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:io';

import 'package:unitool_app/features/signup/data/universities_data.dart';
import 'package:unitool_app/features/signup/logic/signup_cubit.dart';

class UniversityStep extends StatelessWidget {
  const UniversityStep({super.key});

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<SignupCubit>();
    final state = context.watch<SignupCubit>().state;
    final picker = ImagePicker();

    final faculties = egyptUniversities[state.university] ?? [];

    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          DropdownButtonFormField(
            decoration: InputDecoration(
              labelText: "University",
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            value: state.university,
            items: egyptUniversities.keys
                .map((e) => DropdownMenuItem(value: e, child: Text(e)))
                .toList(),
            onChanged: (v) => cubit.updateUniversity(v!),
          ),

          const SizedBox(height: 16),

          DropdownButtonFormField(
            decoration: InputDecoration(
              labelText: "Faculty",
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            value: state.faculty,
            items: faculties
                .map((e) => DropdownMenuItem(value: e, child: Text(e)))
                .toList(),
            onChanged: (v) => cubit.updateFaculty(v!),
          ),

          const SizedBox(height: 16),

          GestureDetector(
            onTap: () async {
              final image = await picker.pickImage(source: ImageSource.gallery);

              if (image != null) {
                cubit.updateImage(image.path);
              }
            },
            child: Container(
              height: 120,
              width: double.infinity,
              decoration: BoxDecoration(
                border: Border.all(),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    "Student ID (Karnay)",
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),

                  const SizedBox(height: 8),

                  Container(
                    height: 120,
                    width: double.infinity,
                    decoration: BoxDecoration(
                      border: Border.all(color: Colors.grey.shade400),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: state.idImagePath == null
                        ? const Center(child: Text("Tap to upload ID"))
                        : Image.file(File(state.idImagePath!)),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

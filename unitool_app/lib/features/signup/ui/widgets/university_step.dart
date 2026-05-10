import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:io';

import 'package:unitool_app/features/signup/data/universities_data.dart';


class SignupUniversityStep extends StatefulWidget {
  const SignupUniversityStep({super.key});

  @override
  State<SignupUniversityStep> createState() => SignupUniversityStepState();
}

class SignupUniversityStepState extends State<SignupUniversityStep> {
  String? selectedUni;
  String? selectedFaculty;
  File? idImage;

  final picker = ImagePicker();

  bool validate() {
    return selectedUni != null &&
        selectedFaculty != null &&
        idImage != null;
  }

  List<String> get faculties =>
      egyptUniversities[selectedUni] ?? [];

  Future pickImage() async {
    final file = await picker.pickImage(source: ImageSource.gallery);
    if (file != null) {
      setState(() => idImage = File(file.path));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        DropdownButtonFormField(
          value: selectedUni,
          items: egyptUniversities.keys
              .map((e) => DropdownMenuItem(value: e, child: Text(e)))
              .toList(),
          onChanged: (val) {
            setState(() {
              selectedUni = val as String?;
              selectedFaculty = null;
            });
          },
          decoration: const InputDecoration(labelText: "University"),
        ),

        const SizedBox(height: 16),

        DropdownButtonFormField(
          value: selectedFaculty,
          items: faculties
              .map((e) => DropdownMenuItem(value: e, child: Text(e)))
              .toList(),
          onChanged: (val) {
            setState(() => selectedFaculty = val as String?);
          },
          decoration: const InputDecoration(labelText: "Faculty"),
        ),

        const SizedBox(height: 16),

        GestureDetector(
          onTap: pickImage,
          child: Container(
            height: 120,
            width: double.infinity,
            decoration: BoxDecoration(
              border: Border.all(color: Colors.grey),
              borderRadius: BorderRadius.circular(12),
            ),
            child: idImage == null
                ? const Center(child: Text("Upload Student ID"))
                : Image.file(idImage!, fit: BoxFit.cover),
          ),
        ),
      ],
    );
  }
}
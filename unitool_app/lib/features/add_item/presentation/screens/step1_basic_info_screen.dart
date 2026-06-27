import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:remixicon/remixicon.dart';

import 'package:unitool_app/core/constants/item_categories.dart';
import '../cubit/add_item_cubit.dart';

class Step1BasicInfoScreen extends StatefulWidget {
  const Step1BasicInfoScreen({super.key, required this.cubit});

  final AddItemCubit cubit;

  @override
  State<Step1BasicInfoScreen> createState() => _Step1BasicInfoScreenState();
}

class _Step1BasicInfoScreenState extends State<Step1BasicInfoScreen> {
  static final List<String> _categoryOptions = ItemCategories.all;

  final _formKey = GlobalKey<FormState>();
  final ImagePicker _picker = ImagePicker();
  late final TextEditingController _titleController;
  late final TextEditingController _descController;
  late String selectedCategory;
  late String selectedCondition;
  String? _imageError;

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(text: widget.cubit.itemData.title);
    _descController = TextEditingController(
      text: widget.cubit.itemData.description,
    );
    selectedCategory = _categoryOptions.contains(widget.cubit.itemData.category)
        ? widget.cubit.itemData.category
        : _categoryOptions.first;
    selectedCondition = widget.cubit.itemData.condition;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descController.dispose();
    super.dispose();
  }

  Future<void> _pickImages() async {
    final totalImages = widget.cubit.totalImageCount;
    final remainingSlots = 5 - totalImages;
    if (remainingSlots <= 0) {
      setState(() => _imageError = 'You can upload up to 5 images.');
      return;
    }

    final pickedImages = await _picker.pickMultiImage(imageQuality: 80);
    if (pickedImages.isEmpty) return;

    // Get the app's temporary directory for storing copies of picked images
    final tempDir = await getTemporaryDirectory();
    final selectedFiles = <File>[];

    for (final xfile in pickedImages.take(remainingSlots)) {
      // Read bytes immediately to capture the data before the temp file is cleaned up
      final bytes = await xfile.readAsBytes();
      // Write to a persistent temporary file with a unique name
      final timestamp = DateTime.now().microsecondsSinceEpoch;
      final tempFile = File('${tempDir.path}/item_image_${timestamp}_${selectedFiles.length}.jpg');
      await tempFile.writeAsBytes(bytes);
      selectedFiles.add(tempFile);
    }

    widget.cubit.setImages([
      ...widget.cubit.itemData.images,
      ...selectedFiles,
    ]);
    setState(() {
      _imageError = pickedImages.length > remainingSlots
          ? 'Only $remainingSlots more image(s) were added.'
          : null;
    });
  }

  bool _validateImages() {
    final imageCount = widget.cubit.totalImageCount;
    if (imageCount == 0) {
      setState(() => _imageError = 'Add at least one image.');
      return false;
    }
    if (imageCount > 5) {
      setState(() => _imageError = 'You can upload up to 5 images.');
      return false;
    }
    setState(() => _imageError = null);
    return true;
  }

  void _saveStep() {
    widget.cubit.updateStep1(
      title: _titleController.text,
      category: selectedCategory,
      description: _descController.text,
      condition: selectedCondition,
    );
  }

  @override
  Widget build(BuildContext context) {
    final isLoading = context.watch<AddItemCubit>().state is AddItemLoading;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20.0),
      child: Form(
        key: _formKey,
        autovalidateMode: AutovalidateMode.onUserInteraction,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFFE8F6F6),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Row(
                children: [
                  const Icon(Remix.lightbulb_line, color: Color(0xFF1DA5A6)),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Use clear photos, describe the condition honestly, and set a competitive rental price.',
                      style: TextStyle(
                        color: Colors.black.withValues(alpha: 0.65),
                        fontSize: 12,
                        height: 1.4,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            const Text(
              'Item Photos *',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 14,
                color: Color(0xFF135A5B),
              ),
            ),
            const SizedBox(height: 8),
            _ImagePickerPanel(
              images: widget.cubit.itemData.images,
              existingImageUrls: widget.cubit.itemData.existingImageUrls,
              onPickImages: isLoading ? null : _pickImages,
              onRemoveImage: isLoading
                  ? null
                  : (index) {
                      widget.cubit.removeImageAt(index);
                      _validateImages();
                    },
              onRemoveExistingImage: isLoading
                  ? null
                  : (index) {
                      widget.cubit.removeExistingImageAt(index);
                      _validateImages();
                    },
            ),
            if (_imageError != null) ...[
              const SizedBox(height: 8),
              Text(
                _imageError!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ],
            const SizedBox(height: 20),
            Card(
              color: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              elevation: 0,
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Item Title *',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(height: 6),
                    TextFormField(
                      controller: _titleController,
                      enabled: !isLoading,
                      textInputAction: TextInputAction.next,
                      decoration: _inputDecoration(
                        'e.g., Scientific Calculator TI-84 Plus',
                      ),
                      validator: (value) {
                        final title = value?.trim() ?? '';
                        if (title.isEmpty) return 'Title is required.';
                        if (title.length < 3) {
                          return 'Title must be at least 3 characters.';
                        }
                        if (title.length > 100) {
                          return 'Title cannot exceed 100 characters.';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Category *',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(height: 6),
                    DropdownButtonFormField<String>(
                      initialValue: selectedCategory,
                      decoration: _inputDecoration(null),
                      items: _categoryOptions
                          .map(
                            (category) => DropdownMenuItem(
                              value: category,
                              child: Text(category),
                            ),
                          )
                          .toList(),
                      onChanged: isLoading
                          ? null
                          : (value) {
                              if (value == null) return;
                              setState(() => selectedCategory = value);
                            },
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Choose a category.';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Description *',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(height: 6),
                    TextFormField(
                      controller: _descController,
                      enabled: !isLoading,
                      maxLines: 4,
                      decoration: _inputDecoration(
                        'Describe your item, its features, and important details.',
                      ),
                      validator: (value) {
                        final description = value?.trim() ?? '';
                        if (description.isEmpty) {
                          return 'Description is required.';
                        }
                        if (description.length < 20) {
                          return 'Description must be at least 20 characters.';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Condition *',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children:
                          [
                            'Brand New',
                            'Like New',
                            'Excellent',
                            'Good',
                            'Fair',
                          ].map((condition) {
                            final isSelected = selectedCondition == condition;
                            return ChoiceChip(
                              label: Text(condition),
                              selected: isSelected,
                              onSelected: isLoading
                                  ? null
                                  : (_) => setState(
                                      () => selectedCondition = condition,
                                    ),
                              selectedColor: const Color(0xFF1DA5A6),
                              labelStyle: TextStyle(
                                fontSize: 11,
                                color: isSelected
                                    ? Colors.white
                                    : Colors.black87,
                                fontWeight: FontWeight.bold,
                              ),
                              backgroundColor: const Color(0xFFF4F8F8),
                              side: BorderSide.none,
                            );
                          }).toList(),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: isLoading ? null : () => Navigator.pop(context),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      side: const BorderSide(color: Color(0xFF1DA5A6)),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Text(
                      'Cancel',
                      style: TextStyle(color: Color(0xFF1DA5A6)),
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: ElevatedButton(
                    onPressed: isLoading
                        ? null
                        : () {
                            final isFormValid =
                                _formKey.currentState?.validate() ?? false;
                            final areImagesValid = _validateImages();
                            if (!isFormValid || !areImagesValid) return;

                            _saveStep();
                            widget.cubit.changePage(1);
                          },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF1DA5A6),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Text(
                      'Next',
                      style: TextStyle(color: Colors.white),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  InputDecoration _inputDecoration(String? hintText) {
    return InputDecoration(
      hintText: hintText,
      fillColor: const Color(0xFFF4F8F8),
      filled: true,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide.none,
      ),
      errorMaxLines: 2,
    );
  }
}

class _ImagePickerPanel extends StatelessWidget {
  const _ImagePickerPanel({
    required this.images,
    required this.existingImageUrls,
    required this.onPickImages,
    required this.onRemoveImage,
    required this.onRemoveExistingImage,
  });

  final List<File> images;
  final List<String> existingImageUrls;
  final VoidCallback? onPickImages;
  final ValueChanged<int>? onRemoveImage;
  final ValueChanged<int>? onRemoveExistingImage;

  int get _totalCount => images.length + existingImageUrls.length;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        border: Border.all(
          color: const Color(0xFF1DA5A6).withValues(alpha: 0.3),
        ),
        borderRadius: BorderRadius.circular(16),
        color: Colors.white,
      ),
      child: Column(
        children: [
          if (_totalCount == 0)
            InkWell(
              onTap: onPickImages,
              borderRadius: BorderRadius.circular(12),
              child: const SizedBox(
                height: 110,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Remix.file_upload_line,
                      color: Color(0xFF1DA5A6),
                      size: 32,
                    ),
                    SizedBox(height: 8),
                    Text(
                      'Select photos',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                        color: Colors.black87,
                      ),
                    ),
                    Text(
                      'PNG or JPG, maximum 5 photos',
                      style: TextStyle(color: Colors.grey, fontSize: 10),
                    ),
                  ],
                ),
              ),
            )
          else
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: _totalCount + (_totalCount < 5 ? 1 : 0),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3,
                crossAxisSpacing: 8,
                mainAxisSpacing: 8,
              ),
              itemBuilder: (context, index) {
                if (index == _totalCount) {
                  return InkWell(
                    onTap: onPickImages,
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      decoration: BoxDecoration(
                        color: const Color(0xFFF4F8F8),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        Remix.image_add_line,
                        color: Color(0xFF1DA5A6),
                      ),
                    ),
                  );
                }

                final isExisting = index < existingImageUrls.length;
                return ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      isExisting
                          ? Image.network(
                              existingImageUrls[index],
                              fit: BoxFit.cover,
                              errorBuilder: (_, _, _) => Container(
                                color: const Color(0xFFF4F8F8),
                                child: const Icon(Remix.image_line),
                              ),
                            )
                          : Image.file(
                              images[index - existingImageUrls.length],
                              fit: BoxFit.cover,
                            ),
                      Positioned(
                        top: 4,
                        right: 4,
                        child: InkWell(
                          onTap: isExisting
                              ? onRemoveExistingImage == null
                                  ? null
                                  : () => onRemoveExistingImage!(index)
                              : onRemoveImage == null
                                  ? null
                                  : () => onRemoveImage!(
                                      index - existingImageUrls.length,
                                    ),
                          child: Container(
                            padding: const EdgeInsets.all(4),
                            decoration: const BoxDecoration(
                              color: Colors.black54,
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Remix.close_line,
                              color: Colors.white,
                              size: 16,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
        ],
      ),
    );
  }
}

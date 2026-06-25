import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:remixicon/remixicon.dart';
import 'package:unitool_app/core/theme/app_color.dart';
import 'package:unitool_app/core/helpers/success_dialog.dart';
import 'package:unitool_app/core/helpers/error_dialog.dart';
import 'package:unitool_app/features/share_hub/presentation/cubit/share_hub_cubit.dart';
import 'package:unitool_app/features/share_hub/domain/entities/share_hub_request.dart';

class CreateRequestScreen extends StatefulWidget {
  const CreateRequestScreen({super.key});

  @override
  State<CreateRequestScreen> createState() => _CreateRequestScreenState();
}

class _CreateRequestScreenState extends State<CreateRequestScreen> {
  final _formKey = GlobalKey<FormState>();
  final _descriptionController = TextEditingController();
  
  NeedPriority _selectedPriority = NeedPriority.normal;
  String? _selectedCategory;
  bool _isSubmitting = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text(
          'New Need',
          style: TextStyle(fontWeight: FontWeight.w900, letterSpacing: 1.2),
        ),
        backgroundColor: Colors.white,
        elevation: 0,
        foregroundColor: AppColors.text,
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // Description
            _buildSectionLabel('What do you need? *'),
            const SizedBox(height: 8),
            TextFormField(
              controller: _descriptionController,
              maxLines: 5,
              decoration: InputDecoration(
                hintText: 'Describe what you need, specifications, timeline...',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                filled: true,
                fillColor: Colors.white,
              ),
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Please describe your need';
                }
                if (value.trim().length < 10) {
                  return 'Please provide more details (at least 10 characters)';
                }
                return null;
              },
            ),

            const SizedBox(height: 24),

            // Priority Selector
            _buildSectionLabel('Priority *'),
            const SizedBox(height: 12),
            _buildPrioritySelector(),

            const SizedBox(height: 24),

            // Category Selector
            _buildSectionLabel('Category *'),
            const SizedBox(height: 12),
            _buildCategorySelector(),

            const SizedBox(height: 32),

            // Submit Button
            SizedBox(
              width: double.infinity,
              height: 56,
              child: ElevatedButton(
                onPressed: _isSubmitting ? null : _publishRequest,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  elevation: 0,
                ),
                child: _isSubmitting
                    ? const SizedBox(
                        height: 24,
                        width: 24,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                        ),
                      )
                    : const Text(
                        'Publish Need',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
              ),
            ),

            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionLabel(String label) {
    return Text(
      label,
      style: const TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w600,
        color: AppColors.text,
      ),
    );
  }

  Widget _buildPrioritySelector() {
    final priorities = [
      {'label': 'Low', 'color': const Color(0xFF4CAF50), 'priority': NeedPriority.low},
      {'label': 'Medium', 'color': const Color(0xFFFF9800), 'priority': NeedPriority.normal},
      {'label': 'Urgent', 'color': const Color(0xFFF44336), 'priority': NeedPriority.urgent},
    ];

    return Row(
      children: priorities.map((priority) {
        final isSelected = _selectedPriority == priority['priority'];
        
        return Expanded(
          child: GestureDetector(
            onTap: () {
              setState(() {
                _selectedPriority = priority['priority'] as NeedPriority;
              });
            },
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              padding: const EdgeInsets.symmetric(vertical: 12),
              decoration: BoxDecoration(
                color: isSelected ? (priority['color'] as Color).withOpacity(0.1) : Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: isSelected ? priority['color'] as Color : AppColors.border,
                  width: 1.5,
                ),
              ),
              child: Text(
                priority['label'] as String,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                  color: isSelected ? priority['color'] as Color : AppColors.text,
                ),
              ),
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildCategorySelector() {
    final categories = [
      'Tools & Equipment',
      'Books & Notes',
      'Academic Help',
      'Project Help',
      'Other',
    ];

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: _selectedCategory,
          hint: const Text('Select category'),
          isExpanded: true,
          items: categories.map((category) {
            return DropdownMenuItem<String>(
              value: category,
              child: Text(category),
            );
          }).toList(),
          onChanged: (value) {
            setState(() {
              _selectedCategory = value;
            });
          },
        ),
      ),
    );
  }

  Future<void> _publishRequest() async {
    debugPrint('=== PUBLISH REQUEST PRESSED ===');
    debugPrint('Description: ${_descriptionController.text.trim()}');
    debugPrint('Priority: $_selectedPriority (${_selectedPriority.displayName})');
    debugPrint('Category: $_selectedCategory');
    
      if (_formKey.currentState!.validate()) {
        if (_selectedCategory == null) {
          debugPrint('VALIDATION FAILED: No category');
          showErrorDialog(
            context,
            title: 'Validation Error',
            message: 'Please select a category',
          );
          return;
        }

      debugPrint('ALL VALIDATIONS PASSED - Calling cubit');
      setState(() {
        _isSubmitting = true;
      });

      try {
        await context.read<ShareHubCubit>().createRequest(
          description: _descriptionController.text.trim(),
          priority: _selectedPriority,
          category: _selectedCategory!,
        );

        if (mounted) {
          showSuccessDialog(
            context,
            title: 'Success!',
            message: 'Your need has been published successfully!',
            onPressed: () {
              Navigator.pop(context);
            },
          );
        }
      } catch (e) {
        if (mounted) {
          showErrorDialog(
            context,
            title: 'Error',
            message: 'Failed to publish need: $e',
          );
        }
      } finally {
        if (mounted) {
          setState(() {
            _isSubmitting = false;
          });
        }
      }
    }
  }

  @override
  void dispose() {
    _descriptionController.dispose();
    super.dispose();
  }
}
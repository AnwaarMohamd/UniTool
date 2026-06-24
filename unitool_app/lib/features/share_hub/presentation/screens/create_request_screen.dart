import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:remixicon/remixicon.dart';
import 'package:unitool_app/core/theme/app_color.dart';
import 'package:unitool_app/features/share_hub/presentation/cubit/share_hub_cubit.dart';
import 'package:unitool_app/features/share_hub/domain/entities/share_hub_request.dart';

class CreateRequestScreen extends StatefulWidget {
  const CreateRequestScreen({super.key});

  @override
  State<CreateRequestScreen> createState() => _CreateRequestScreenState();
}

class _CreateRequestScreenState extends State<CreateRequestScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  
  RequestType? _selectedType;
  String? _selectedCategory;
  UrgencyLevel? _selectedUrgency;
  BudgetType _selectedBudget = BudgetType.free;
  List<String> _selectedImages = [];
  bool _isSubmitting = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text(
          'New Request',
          style: TextStyle(fontWeight: FontWeight.w900, letterSpacing: 1.2),
        ),
        backgroundColor: Colors.white,
        elevation: 0,
        foregroundColor: AppColors.text,
        actions: [
          TextButton(
            onPressed: _saveDraft,
            child: const Text(
              'Save Draft',
              style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // Request Type Selector
            _buildSectionLabel('What type of request?'),
            const SizedBox(height: 12),
            _buildRequestTypeSelector(),
            
            const SizedBox(height: 24),
            
            // Category Selector
            _buildSectionLabel('Category'),
            const SizedBox(height: 12),
            _buildCategorySelector(),
            
            const SizedBox(height: 24),
            
            // Title
            _buildSectionLabel('Title *'),
            const SizedBox(height: 8),
            TextFormField(
              controller: _titleController,
              maxLength: 60,
              decoration: InputDecoration(
                hintText: 'e.g., Need Arduino Uno for project',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                filled: true,
                fillColor: Colors.white,
                counterText: '',
              ),
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Please enter a title';
                }
                return null;
              },
            ),
            
            const SizedBox(height: 24),
            
            // Description
            _buildSectionLabel('Description *'),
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
                  return 'Please enter a description';
                }
                return null;
              },
            ),
            
            const SizedBox(height: 24),
            
            // Photos
            _buildSectionLabel('Photos (Optional)'),
            const SizedBox(height: 12),
            _buildPhotoUploader(),
            
            const SizedBox(height: 24),
            
            // Budget
            _buildSectionLabel('Budget'),
            const SizedBox(height: 12),
            _buildBudgetSelector(),
            
            const SizedBox(height: 24),
            
            // Urgency
            _buildSectionLabel('Urgency'),
            const SizedBox(height: 12),
            _buildUrgencySelector(),
            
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
                        'Publish Request',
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

  Widget _buildRequestTypeSelector() {
    final types = [
      {'label': 'Borrow', 'icon': Remix.hourglass_line, 'color': const Color(0xFF9C27B0), 'type': RequestType.borrow},
      {'label': 'Rent', 'icon': Remix.money_dollar_circle_line, 'color': const Color(0xFF2196F3), 'type': RequestType.rent},
      {'label': 'Buy', 'icon': Remix.shopping_cart_line, 'color': const Color(0xFF4CAF50), 'type': RequestType.buy},
      {'label': 'Need Help', 'icon': Remix.question_line, 'color': const Color(0xFFFF9800), 'type': RequestType.needHelp},
    ];

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        childAspectRatio: 2.5,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
      ),
      itemCount: types.length,
      itemBuilder: (context, index) {
        final type = types[index];
        final isSelected = _selectedType == type['type'];
        
        return GestureDetector(
          onTap: () {
            setState(() {
              _selectedType = type['type'] as RequestType;
            });
          },
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            decoration: BoxDecoration(
              color: isSelected ? (type['color'] as Color).withOpacity(0.1) : Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: isSelected ? type['color'] as Color : AppColors.border,
                width: 2,
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  type['icon'] as IconData,
                  color: isSelected ? type['color'] as Color : AppColors.grey,
                  size: 20,
                ),
                const SizedBox(width: 8),
                Text(
                  type['label'] as String,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                    color: isSelected ? type['color'] as Color : AppColors.text,
                  ),
                ),
              ],
            ),
          ),
        );
      },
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

  Widget _buildPhotoUploader() {
    return Row(
      children: [
        ..._selectedImages.map((image) {
          return Container(
            width: 80,
            height: 80,
            margin: const EdgeInsets.only(right: 8),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              image: DecorationImage(
                image: NetworkImage(image),
                fit: BoxFit.cover,
              ),
            ),
            child: Positioned(
              top: 4,
              right: 4,
              child: GestureDetector(
                onTap: () {
                  setState(() {
                    _selectedImages.remove(image);
                  });
                },
                child: Container(
                  width: 24,
                  height: 24,
                  decoration: BoxDecoration(
                    color: AppColors.error,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.close, size: 16, color: Colors.white),
                ),
              ),
            ),
          );
        }).toList(),
        if (_selectedImages.length < 3)
          GestureDetector(
            onTap: _pickImage,
            child: Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.border, style: BorderStyle.solid),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.add_photo_alternate_outlined, size: 32, color: AppColors.grey),
                  const SizedBox(height: 4),
                  Text(
                    'Add Photo',
                    style: TextStyle(fontSize: 11, color: AppColors.grey),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildBudgetSelector() {
    final budgets = [
      {'label': 'Free', 'type': BudgetType.free},
      {'label': 'Monetary', 'type': BudgetType.monetary},
      {'label': 'Barter', 'type': BudgetType.barter},
    ];

    return Row(
      children: budgets.map((budget) {
        final isSelected = _selectedBudget == budget['type'];
        return Expanded(
          child: _BudgetOption(
            label: budget['label'] as String,
            isSelected: isSelected,
            onTap: () {
              setState(() {
                _selectedBudget = budget['type'] as BudgetType;
              });
            },
          ),
        );
      }).toList(),
    );
  }

  Widget _buildUrgencySelector() {
    final urgencies = [
      {'label': 'Normal', 'color': AppColors.grey, 'level': UrgencyLevel.normal},
      {'label': 'Urgent', 'color': const Color(0xFFFF9800), 'level': UrgencyLevel.urgent},
      {'label': 'Very Urgent', 'color': const Color(0xFFF44336), 'level': UrgencyLevel.veryUrgent},
    ];

    return Row(
      children: urgencies.map((urgency) {
        final isSelected = _selectedUrgency == urgency['level'];
        
        return Expanded(
          child: GestureDetector(
            onTap: () {
              setState(() {
                _selectedUrgency = urgency['level'] as UrgencyLevel;
              });
            },
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              padding: const EdgeInsets.symmetric(vertical: 12),
              decoration: BoxDecoration(
                color: isSelected ? (urgency['color'] as Color).withOpacity(0.1) : Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: isSelected ? urgency['color'] as Color : AppColors.border,
                  width: 1.5,
                ),
              ),
              child: Text(
                urgency['label'] as String,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                  color: isSelected ? urgency['color'] as Color : AppColors.text,
                ),
              ),
            ),
          ),
        );
      }).toList(),
    );
  }

  void _pickImage() {
    setState(() {
      if (_selectedImages.length < 3) {
        _selectedImages.add('https://via.placeholder.com/150');
      }
    });
  }

  void _saveDraft() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Draft saved')),
    );
  }

  Future<void> _publishRequest() async {
    debugPrint('=== PUBLISH REQUEST PRESSED ===');
    debugPrint('Form validation: ${_formKey.currentState?.validate() ?? false}');
    debugPrint('Type: $_selectedType, Category: $_selectedCategory, Urgency: $_selectedUrgency');
    debugPrint('Budget: $_selectedBudget, Title: ${_titleController.text.trim()}');
    
    if (_formKey.currentState!.validate()) {
      if (_selectedType == null) {
        debugPrint('VALIDATION FAILED: No request type');
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Please select a request type')),
        );
        return;
      }

      if (_selectedCategory == null) {
        debugPrint('VALIDATION FAILED: No category');
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Please select a category')),
        );
        return;
      }

      if (_selectedUrgency == null) {
        debugPrint('VALIDATION FAILED: No urgency');
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Please select urgency level')),
        );
        return;
      }

      debugPrint('ALL VALIDATIONS PASSED - Calling cubit');
      setState(() {
        _isSubmitting = true;
      });

      try {
        await context.read<ShareHubCubit>().createRequest(
          title: _titleController.text.trim(),
          description: _descriptionController.text.trim(),
          requestType: _selectedType!,
          budgetType: _selectedBudget,
          urgency: _selectedUrgency!,
          category: _selectedCategory!,
          images: _selectedImages,
          location: null,
        );

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Request published successfully!'),
              backgroundColor: Colors.green,
            ),
          );
          Navigator.pop(context);
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Failed to publish request: $e'),
              backgroundColor: Colors.red,
            ),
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
    _titleController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }
}

class _BudgetOption extends StatelessWidget {
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const _BudgetOption({
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primary.withOpacity(0.1) : Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? AppColors.primary : AppColors.border,
            width: 1.5,
          ),
        ),
        child: Text(
          label,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 13,
            fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
            color: isSelected ? AppColors.primary : AppColors.text,
          ),
        ),
      ),
    );
  }
}
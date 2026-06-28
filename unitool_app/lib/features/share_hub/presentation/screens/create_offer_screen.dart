import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image_picker/image_picker.dart';
import 'package:remixicon/remixicon.dart';
import 'package:unitool_app/core/theme/app_color.dart';
import 'package:unitool_app/features/share_hub/domain/entities/share_hub_offer.dart';
import 'package:unitool_app/features/share_hub/presentation/cubit/share_hub_cubit.dart';

class CreateOfferScreen extends StatefulWidget {
  const CreateOfferScreen({super.key, required this.needId});

  final String needId;

  @override
  State<CreateOfferScreen> createState() => _CreateOfferScreenState();
}

class _CreateOfferScreenState extends State<CreateOfferScreen> {
  final _formKey = GlobalKey<FormState>();
  final _messageController = TextEditingController();
  final _priceController = TextEditingController();

  OfferType _selectedOfferType = OfferType.sale;
  String _selectedRentalPeriod = 'Daily';
  String? _selectedImagePath;
  bool _showImageError = false;
  bool _isSubmitting = false;

  @override
  void dispose() {
    _messageController.dispose();
    _priceController.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    try {
      final picker = ImagePicker();
      final picked = await picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 80,
      );

      if (picked != null && mounted) {
        setState(() {
          _selectedImagePath = picked.path;
          _showImageError = false;
        });
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Failed to pick image: $e')));
    }
  }

  Future<void> _submitOffer() async {
    final hasImage = _selectedImagePath != null;
    setState(() => _showImageError = !hasImage);

    if (!_formKey.currentState!.validate() || !hasImage) return;

    setState(() => _isSubmitting = true);

    try {
      await context.read<ShareHubCubit>().createOffer(
        needId: widget.needId,
        message: _messageController.text.trim(),
        offerType: _selectedOfferType,
        price: double.parse(_priceController.text.trim()),
        rentalPeriod: _selectedOfferType == OfferType.rental
            ? _selectedRentalPeriodValue()
            : null,
        imagePath: _selectedImagePath,
      );

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Offer submitted successfully')),
      );
      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Failed to create offer: $e')));
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text(
          'Create Offer',
          style: TextStyle(fontWeight: FontWeight.w900, letterSpacing: 1.1),
        ),
        backgroundColor: Colors.white,
        elevation: 0,
        foregroundColor: AppColors.text,
      ),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              _buildSectionLabel('Offer type *'),
              const SizedBox(height: 12),
              _buildOfferTypeSelector(),
              const SizedBox(height: 24),
              _buildSectionLabel('Description *'),
              const SizedBox(height: 8),
              TextFormField(
                controller: _messageController,
                maxLines: 4,
                decoration: _inputDecoration(
                  hintText:
                      'Describe your offer, condition, and included items',
                  icon: Remix.file_text_line,
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Please describe your offer';
                  }
                  if (value.trim().length < 10) {
                    return 'Please add at least 10 characters';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 20),
              _buildSectionLabel(
                _selectedOfferType == OfferType.rental
                    ? 'Price ${_pricePeriodLabel()} (EGP) *'
                    : 'Price (EGP) *',
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: _priceController,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                textInputAction: _selectedOfferType == OfferType.rental
                    ? TextInputAction.next
                    : TextInputAction.done,
                decoration: _inputDecoration(
                  hintText: '0.00',
                  icon: Remix.money_dollar_circle_line,
                ),
                validator: (value) {
                  final text = value?.trim() ?? '';
                  if (text.isEmpty) return 'Please enter a price';

                  final price = double.tryParse(text);
                  if (price == null || price <= 0) {
                    return 'Please enter a valid price above 0';
                  }
                  return null;
                },
              ),
              if (_selectedOfferType == OfferType.rental) ...[
                const SizedBox(height: 20),
                _buildSectionLabel('Rental period *'),
                const SizedBox(height: 10),
                _buildRentalPeriodTabs(),
                const SizedBox(height: 8),
                Text(
                  _rentalPriceHint(),
                  style: TextStyle(
                    fontSize: 12,
                    height: 1.35,
                    color: AppColors.grey,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
              const SizedBox(height: 24),
              _buildSectionLabel('Image *'),
              const SizedBox(height: 8),
              _buildImagePicker(),
              if (_showImageError) ...[
                const SizedBox(height: 8),
                const Text(
                  'Please add an image',
                  style: TextStyle(color: AppColors.error, fontSize: 12),
                ),
              ],
              const SizedBox(height: 32),
              SizedBox(
                width: double.infinity,
                height: 56,
                child: ElevatedButton.icon(
                  onPressed: _isSubmitting ? null : _submitOffer,
                  icon: _isSubmitting
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            valueColor: AlwaysStoppedAnimation<Color>(
                              Colors.white,
                            ),
                          ),
                        )
                      : const Icon(Remix.send_plane_line, color: Colors.white),
                  label: Text(
                    _isSubmitting ? 'Submitting...' : 'Submit Offer',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    disabledBackgroundColor: AppColors.grey,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    elevation: 0,
                  ),
                ),
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSectionLabel(String label) {
    return Text(
      label,
      style: const TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w700,
        color: AppColors.text,
      ),
    );
  }

  Widget _buildOfferTypeSelector() {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Expanded(
            child: _buildTypeChip(
              label: 'Sale',
              icon: Remix.shopping_bag_line,
              isSelected: _selectedOfferType == OfferType.sale,
              onTap: () => setState(() {
                _selectedOfferType = OfferType.sale;
              }),
            ),
          ),
          Expanded(
            child: _buildTypeChip(
              label: 'Rent',
              icon: Remix.calendar_line,
              isSelected: _selectedOfferType == OfferType.rental,
              onTap: () =>
                  setState(() => _selectedOfferType = OfferType.rental),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRentalPeriodTabs() {
    final periods = const [
      'Daily',
      'Weekly',
      'Monthly',
      'Semester (3mo)',
      'Yearly',
    ];

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Wrap(
        spacing: 6,
        runSpacing: 6,
        children: [
          for (final period in periods)
            _buildRentalPeriodChip(
              label: period,
              isSelected: _selectedRentalPeriod == period,
              onTap: () => setState(() => _selectedRentalPeriod = period),
            ),
        ],
      ),
    );
  }

  Widget _buildRentalPeriodChip({
    required String label,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primary : AppColors.background,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? AppColors.primary : AppColors.border,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w800,
            color: isSelected ? Colors.white : AppColors.text,
          ),
        ),
      ),
    );
  }

  String _pricePeriodLabel() {
    switch (_selectedRentalPeriod) {
      case 'Daily':
        return 'per day';
      case 'Weekly':
        return 'per week';
      case 'Monthly':
        return 'per month';
      case 'Semester (3mo)':
        return 'per semester';
      case 'Yearly':
        return 'per year';
      default:
        return 'per period';
    }
  }

  String _rentalPriceHint() {
    return 'The entered amount will be calculated ${_pricePeriodLabel()} based on your selected rental period.';
  }

  String _selectedRentalPeriodValue() {
    switch (_selectedRentalPeriod) {
      case 'Daily':
        return 'daily';
      case 'Weekly':
        return 'weekly';
      case 'Monthly':
        return 'monthly';
      case 'Semester (3mo)':
        return 'semester';
      case 'Yearly':
        return 'yearly';
      default:
        return 'daily';
    }
  }

  Widget _buildTypeChip({
    required String label,
    required IconData icon,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        height: 48,
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primary : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 18,
              color: isSelected ? Colors.white : AppColors.text,
            ),
            const SizedBox(width: 8),
            Text(
              label,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: isSelected ? Colors.white : AppColors.text,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildImagePicker() {
    return InkWell(
      onTap: _isSubmitting ? null : _pickImage,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        width: double.infinity,
        height: 180,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: _showImageError
                ? AppColors.error
                : _selectedImagePath != null
                ? AppColors.primary
                : AppColors.border,
            width: 1.5,
          ),
        ),
        child: _selectedImagePath == null
            ? Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: const [
                  Icon(Remix.image_add_line, size: 34, color: AppColors.grey),
                  SizedBox(height: 8),
                  Text(
                    'Add Image',
                    style: TextStyle(
                      color: AppColors.text,
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              )
            : Stack(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(14),
                    child: Image.file(
                      File(_selectedImagePath!),
                      width: double.infinity,
                      height: 180,
                      fit: BoxFit.cover,
                    ),
                  ),
                  Positioned(
                    top: 8,
                    right: 8,
                    child: IconButton.filled(
                      onPressed: _isSubmitting
                          ? null
                          : () => setState(() => _selectedImagePath = null),
                      icon: const Icon(Icons.close, size: 18),
                      style: IconButton.styleFrom(
                        backgroundColor: Colors.black54,
                        foregroundColor: Colors.white,
                      ),
                    ),
                  ),
                ],
              ),
      ),
    );
  }

  InputDecoration _inputDecoration({
    required String hintText,
    required IconData icon,
  }) {
    return InputDecoration(
      hintText: hintText,
      prefixIcon: Icon(icon, size: 20),
      filled: true,
      fillColor: Colors.white,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: AppColors.border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: AppColors.border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
      ),
    );
  }
}

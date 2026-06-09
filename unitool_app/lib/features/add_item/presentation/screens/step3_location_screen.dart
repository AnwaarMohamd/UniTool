import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:remixicon/remixicon.dart';

import '../cubit/add_item_cubit.dart';

class Step3LocationScreen extends StatefulWidget {
  const Step3LocationScreen({super.key, required this.cubit});

  final AddItemCubit cubit;

  @override
  State<Step3LocationScreen> createState() => _Step3LocationScreenState();
}

class _Step3LocationScreenState extends State<Step3LocationScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _locationController;
  DateTime? selectedDate;

  @override
  void initState() {
    super.initState();
    _locationController = TextEditingController(
      text: widget.cubit.itemData.location,
    );
    selectedDate = widget.cubit.itemData.availabilityDate;
  }

  @override
  void dispose() {
    _locationController.dispose();
    super.dispose();
  }

  void _saveStep() {
    final date = selectedDate;
    if (date == null) return;
    widget.cubit.updateStep3(
      availabilityDate: date,
      location: _locationController.text,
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
              child: const Row(
                children: [
                  Icon(Remix.shield_check_line, color: Color(0xFF1DA5A6)),
                  SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Fill in availability and pickup location to list your tool.',
                      style: TextStyle(color: Colors.black54, fontSize: 12),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Card(
              color: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      children: [
                        Icon(Remix.map_pin_line, color: Color(0xFF1DA5A6)),
                        SizedBox(width: 8),
                        Text(
                          'Availability & Location',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Available From *',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(height: 6),
                    TextFormField(
                      key: ValueKey(selectedDate?.toIso8601String() ?? 'empty'),
                      readOnly: true,
                      enabled: !isLoading,
                      initialValue: selectedDate == null
                          ? ''
                          : _formatDate(selectedDate!),
                      decoration: _inputDecoration(
                        hintText: 'Choose availability date',
                        suffixIcon: const Icon(
                          Remix.calendar_event_line,
                          size: 18,
                        ),
                      ),
                      validator: (_) {
                        final date = selectedDate;
                        if (date == null) {
                          return 'Availability date is required.';
                        }
                        final today = DateTime.now();
                        final todayOnly = DateTime(
                          today.year,
                          today.month,
                          today.day,
                        );
                        final selectedOnly = DateTime(
                          date.year,
                          date.month,
                          date.day,
                        );
                        if (selectedOnly.isBefore(todayOnly)) {
                          return 'Availability date cannot be before today.';
                        }
                        return null;
                      },
                      onTap: () async {
                        final now = DateTime.now();
                        final today = DateTime(now.year, now.month, now.day);
                        final picked = await showDatePicker(
                          context: context,
                          initialDate: selectedDate ?? today,
                          firstDate: today,
                          lastDate: DateTime(2030),
                        );
                        if (picked != null) {
                          setState(() => selectedDate = picked);
                          _formKey.currentState?.validate();
                        }
                      },
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Pickup Location *',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(height: 6),
                    TextFormField(
                      controller: _locationController,
                      enabled: !isLoading,
                      textInputAction: TextInputAction.done,
                      decoration: _inputDecoration(
                        hintText: 'e.g., Main Campus, Building 5',
                        prefixIcon: const Icon(
                          Remix.map_pin_line,
                          size: 18,
                          color: Colors.grey,
                        ),
                      ),
                      validator: (value) {
                        final location = value?.trim() ?? '';
                        if (location.isEmpty) return 'Location is required.';
                        if (location.length < 3) {
                          return 'Location must be at least 3 characters.';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: AspectRatio(
                        aspectRatio: 16 / 7,
                        child: Image.network(
                          'https://images.unsplash.com/photo-1524661135-423995f22d0b?q=80&w=600&auto=format&fit=crop',
                          fit: BoxFit.cover,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFF0F4F8),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Row(
                children: [
                  Icon(Remix.information_line, color: Colors.blue, size: 18),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Semester rentals often get more attention from engineering students.',
                      style: TextStyle(fontSize: 11, color: Colors.black87),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: isLoading
                        ? null
                        : () {
                            if (_formKey.currentState?.validate() ?? false) {
                              _saveStep();
                            }
                            widget.cubit.changePage(1);
                          },
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      side: const BorderSide(color: Color(0xFF1DA5A6)),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Text(
                      'Back',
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
                            final isValid =
                                _formKey.currentState?.validate() ?? false;
                            if (!isValid) return;

                            _saveStep();
                            widget.cubit.submitListing();
                          },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF1DA5A6),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: isLoading
                        ? const SizedBox(
                            height: 18,
                            width: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Text(
                            'List This Item',
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                            ),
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

  InputDecoration _inputDecoration({
    String? hintText,
    Widget? prefixIcon,
    Widget? suffixIcon,
  }) {
    return InputDecoration(
      hintText: hintText,
      prefixIcon: prefixIcon,
      suffixIcon: suffixIcon,
      fillColor: const Color(0xFFF4F8F8),
      filled: true,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide.none,
      ),
      errorMaxLines: 2,
    );
  }

  String _formatDate(DateTime date) {
    return '${date.month}/${date.day}/${date.year}';
  }
}

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:remixicon/remixicon.dart';

import '../cubit/add_item_cubit.dart';

class Step2PricingScreen extends StatefulWidget {
  const Step2PricingScreen({super.key, required this.cubit});

  final AddItemCubit cubit;

  @override
  State<Step2PricingScreen> createState() => _Step2PricingScreenState();
}

class _Step2PricingScreenState extends State<Step2PricingScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _priceController;
  late final TextEditingController _depositController;
  late final TextEditingController _quantityController;
  late String selectedPeriod;
  String? _periodError;

  final List<Map<String, Object>> periods = const [
    {'title': 'Per Hour', 'icon': Remix.time_line, 'color': Colors.red},
    {'title': 'Per Day', 'icon': Remix.calendar_2_line, 'color': Colors.blue},
    {
      'title': 'Per Week',
      'icon': Remix.calendar_todo_line,
      'color': Colors.purple,
    },
    {'title': 'Per Month', 'icon': Remix.calendar_line, 'color': Colors.green},
    {
      'title': 'Per Semester',
      'icon': Remix.graduation_cap_line,
      'color': Colors.orange,
    },
  ];

  @override
  void initState() {
    super.initState();
    _priceController = TextEditingController(
      text: widget.cubit.itemData.price > 0
          ? _formatNumber(widget.cubit.itemData.price)
          : '',
    );
    _depositController = TextEditingController(
      text: widget.cubit.itemData.deposit != null
          ? _formatNumber(widget.cubit.itemData.deposit!)
          : '',
    );
    _quantityController = TextEditingController(
      text: widget.cubit.itemData.quantity.toString(),
    );
    selectedPeriod = widget.cubit.itemData.rentalPeriod;
  }

  @override
  void dispose() {
    _priceController.dispose();
    _depositController.dispose();
    _quantityController.dispose();
    super.dispose();
  }

  void _saveStep() {
    final isForRent = widget.cubit.itemData.isForRent;
    widget.cubit.updateStep2(
      price: double.parse(_priceController.text.trim()),
      deposit: !isForRent || _depositController.text.trim().isEmpty
          ? null
          : double.parse(_depositController.text.trim()),
      rentalPeriod: isForRent ? selectedPeriod : '',
      quantity: isForRent
          ? 1
          : int.tryParse(_quantityController.text.trim()) ?? 1,
    );
  }

  bool _validatePeriod() {
    if (widget.cubit.itemData.isForSale) return true;
    if (selectedPeriod.trim().isEmpty) {
      setState(() => _periodError = 'Choose a rental period.');
      return false;
    }
    setState(() => _periodError = null);
    return true;
  }

  @override
  Widget build(BuildContext context) {
    final isLoading = context.watch<AddItemCubit>().state is AddItemLoading;
    final isForRent = widget.cubit.itemData.isForRent;
    final pricingTitle = isForRent ? 'Rental Costs' : 'Sale Price';
    final priceLabel = isForRent ? 'Rental Price *' : 'Sale Price *';

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20.0),
      child: Form(
        key: _formKey,
        autovalidateMode: AutovalidateMode.onUserInteraction,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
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
                    Row(
                      children: [
                        const Icon(Remix.bank_card_line, color: Color(0xFF1DA5A6)),
                        const SizedBox(width: 8),
                        Text(
                          pricingTitle,
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Text(
                      priceLabel,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(height: 6),
                    TextFormField(
                      controller: _priceController,
                      enabled: !isLoading,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      inputFormatters: [
                        FilteringTextInputFormatter.allow(
                          RegExp(r'^\d*\.?\d{0,2}'),
                        ),
                      ],
                      decoration: _inputDecoration(),
                      validator: (value) {
                        final price = double.tryParse(value?.trim() ?? '');
                        if (price == null) return 'Price is required.';
                        if (price <= 0) return 'Price must be greater than 0.';
                        return null;
                      },
                    ),
                    if (isForRent) ...[
                      const SizedBox(height: 16),
                      const Text(
                        'Security Deposit (Optional)',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                          color: Colors.grey,
                        ),
                      ),
                      const SizedBox(height: 6),
                      TextFormField(
                        controller: _depositController,
                        enabled: !isLoading,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        inputFormatters: [
                          FilteringTextInputFormatter.allow(
                            RegExp(r'^\d*\.?\d{0,2}'),
                          ),
                        ],
                        decoration: _inputDecoration(),
                        validator: (value) {
                          final text = value?.trim() ?? '';
                          if (text.isEmpty) return null;
                          final deposit = double.tryParse(text);
                          if (deposit == null) return 'Enter a valid deposit.';
                          if (deposit < 0) return 'Deposit cannot be negative.';
                          return null;
                        },
                      ),
                    ],
                    if (!isForRent) ...[
                      const SizedBox(height: 16),
                      const Text(
                        'Quantity Available',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                          color: Colors.grey,
                        ),
                      ),
                      const SizedBox(height: 6),
                      TextFormField(
                        controller: _quantityController,
                        enabled: !isLoading,
                        keyboardType: TextInputType.number,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                        ],
                        decoration: _inputDecoration(prefixText: ''),
                        validator: (value) {
                          final quantity = int.tryParse(value?.trim() ?? '');
                          if (quantity == null) return 'Quantity is required.';
                          if (quantity < 1) return 'Quantity must be at least 1.';
                          return null;
                        },
                      ),
                    ],
                  ],
                ),
              ),
            ),
            if (isForRent) ...[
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
                          Icon(Remix.calendar_line, color: Color(0xFF1DA5A6)),
                          SizedBox(width: 8),
                          Text(
                            'Select Rental Period *',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      LayoutBuilder(
                        builder: (context, constraints) {
                          final crossAxisCount = constraints.maxWidth < 360
                              ? 1
                              : 2;
                          return GridView.builder(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            gridDelegate:
                                SliverGridDelegateWithFixedCrossAxisCount(
                                  crossAxisCount: crossAxisCount,
                                  crossAxisSpacing: 12,
                                  mainAxisSpacing: 12,
                                  childAspectRatio: crossAxisCount == 1
                                      ? 3.8
                                      : 1.55,
                                ),
                            itemCount: periods.length,
                            itemBuilder: (context, index) {
                              final period = periods[index];
                              final title = period['title']! as String;
                              final isSelected = selectedPeriod == title;
                              return InkWell(
                                onTap: isLoading
                                    ? null
                                    : () {
                                        setState(() {
                                          selectedPeriod = title;
                                          _periodError = null;
                                        });
                                      },
                                borderRadius: BorderRadius.circular(12),
                                child: Container(
                                  decoration: BoxDecoration(
                                    color: isSelected
                                        ? const Color(
                                            0xFF1DA5A6,
                                          ).withValues(alpha: 0.05)
                                        : const Color(0xFFF4F8F8),
                                    border: Border.all(
                                      color: isSelected
                                          ? const Color(0xFF1DA5A6)
                                          : Colors.transparent,
                                      width: 1.5,
                                    ),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Icon(
                                        period['icon']! as IconData,
                                        color: period['color']! as Color,
                                      ),
                                      const SizedBox(height: 8),
                                      Text(
                                        title,
                                        textAlign: TextAlign.center,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 12,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          );
                        },
                      ),
                      if (_periodError != null) ...[
                        const SizedBox(height: 8),
                        Text(
                          _periodError!,
                          style: TextStyle(
                            color: Theme.of(context).colorScheme.error,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ],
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
                            widget.cubit.changePage(0);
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
                            final isFormValid =
                                _formKey.currentState?.validate() ?? false;
                            final isPeriodValid = _validatePeriod();
                            if (!isFormValid || !isPeriodValid) return;

                            _saveStep();
                            widget.cubit.changePage(2);
                          },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF1DA5A6),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Text(
                      'Next Step',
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

  InputDecoration _inputDecoration({String prefixText = 'EGP  '}) {
    return InputDecoration(
      prefixText: prefixText,
      fillColor: const Color(0xFFF4F8F8),
      filled: true,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide.none,
      ),
      errorMaxLines: 2,
    );
  }

  String _formatNumber(double value) {
    return value % 1 == 0 ? value.toStringAsFixed(0) : value.toString();
  }
}

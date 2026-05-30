import 'package:flutter/material.dart';
import '../cubit/add_item_cubit.dart';

class Step2PricingScreen extends StatefulWidget {
  final AddItemCubit cubit;
  const Step2PricingScreen({super.key, required this.cubit});

  @override
  State<Step2PricingScreen> createState() => _Step2PricingScreenState();
}

class _Step2PricingScreenState extends State<Step2PricingScreen> {
  late TextEditingController _priceController;
  late TextEditingController _depositController;
  late String selectedPeriod;

  final List<Map<String, dynamic>> periods = [
    {'title': 'Per Hour', 'icon': Icons.access_time, 'color': Colors.red},
    {'title': 'Per Day', 'icon': Icons.calendar_today, 'color': Colors.blue},
    {'title': 'Per Week', 'icon': Icons.date_range, 'color': Colors.purple},
    {'title': 'Per Month', 'icon': Icons.calendar_month, 'color': Colors.green},
    {'title': 'Per Semester', 'icon': Icons.school, 'color': Colors.orange},
  ];

  @override
  void initState() {
    super.initState();
    _priceController = TextEditingController(
      text: widget.cubit.itemData.price > 0
          ? widget.cubit.itemData.price.toStringAsFixed(0)
          : '',
    );
    _depositController = TextEditingController(
      text: widget.cubit.itemData.deposit != null
          ? widget.cubit.itemData.deposit!.toStringAsFixed(0)
          : '',
    );
    selectedPeriod = widget.cubit.itemData.rentalPeriod;
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20.0),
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
                  const Row(
                    children: [
                      Icon(Icons.payments_outlined, color: Color(0xFF1DA5A6)),
                      SizedBox(width: 8),
                      Text(
                        'Rental Costs',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Rental Price *',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
                  ),
                  const SizedBox(height: 6),
                  TextField(
                    controller: _priceController,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      prefixText: 'EGP  ',
                      fillColor: const Color(0xFFF4F8F8),
                      filled: true,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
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
                  TextField(
                    controller: _depositController,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      prefixText: 'EGP  ',
                      fillColor: const Color(0xFFF4F8F8),
                      filled: true,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                ],
              ),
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
                      Icon(
                        Icons.calendar_month_outlined,
                        color: Color(0xFF1DA5A6),
                      ),
                      SizedBox(width: 8),
                      Text(
                        'Select Rental Period',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          crossAxisSpacing: 12,
                          mainAxisSpacing: 12,
                          childAspectRatio: 1.4,
                        ),
                    itemCount: periods.length,
                    itemBuilder: (context, index) {
                      bool isSelected =
                          selectedPeriod == periods[index]['title'];
                      return InkWell(
                        onTap: () => setState(
                          () => selectedPeriod = periods[index]['title']!,
                        ),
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
                                periods[index]['icon'],
                                color: periods[index]['color'],
                              ),
                              const SizedBox(height: 8),
                              Text(
                                periods[index]['title'],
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
                  onPressed: () => widget.cubit.changePage(0),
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
                  onPressed: () {
                    widget.cubit.updateStep2(
                      price: double.tryParse(_priceController.text) ?? 0.0,
                      deposit: double.tryParse(_depositController.text),
                      rentalPeriod: selectedPeriod,
                    );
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
    );
  }
}

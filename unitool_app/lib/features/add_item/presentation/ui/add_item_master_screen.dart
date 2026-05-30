import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../cubit/add_item_cubit.dart';
import 'step1_basic_info_screen.dart';
import 'step2_pricing_screen.dart';
import 'step3_location_screen.dart';

class AddItemMasterScreen extends StatefulWidget {
  const AddItemMasterScreen({super.key});

  @override
  State<AddItemMasterScreen> createState() => _AddItemMasterScreenState();
}

class _AddItemMasterScreenState extends State<AddItemMasterScreen> {
  final PageController _pageController = PageController();

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => AddItemCubit(),
      child: Scaffold(
        backgroundColor: const Color(0xFFF8FBFB),
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back, color: Color(0xFF135A5B)),
            onPressed: () {
              final cubit = context.read<AddItemCubit>();
              if (cubit.currentPage > 0) {
                cubit.changePage(cubit.currentPage - 1);
              } else {
                Navigator.pop(context);
              }
            },
          ),
          title: const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'List a New Item',
                style: TextStyle(
                  color: Color(0xFF135A5B),
                  fontWeight: FontWeight.bold,
                  fontSize: 18,
                ),
              ),
              Text(
                'UniTool Student Marketplace',
                style: TextStyle(color: Colors.grey, fontSize: 11),
              ),
            ],
          ),
          actions: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0),
              child: CircleAvatar(
                backgroundColor: const Color(0xFF1DA5A6).withValues(alpha: 0.1),
                child: const Text(
                  'UT',
                  style: TextStyle(
                    color: Color(0xFF1DA5A6),
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          ],
        ),
        body: BlocConsumer<AddItemCubit, AddItemState>(
          listener: (context, state) {
            if (state is AddItemPageChanged) {
              _pageController.animateToPage(
                state.currentPage,
                duration: const Duration(milliseconds: 300),
                curve: Curves.easeInOut,
              );
            }
            if (state is AddItemSuccess) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Item listed successfully!')),
              );
              Navigator.pop(context);
            }
            if (state is AddItemError) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('Error: ${state.message}'),
                  backgroundColor: Colors.red,
                ),
              );
            }
          },
          builder: (context, state) {
            final cubit = context.read<AddItemCubit>();
            return Column(
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20.0,
                    vertical: 10,
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'STEP ${cubit.currentPage + 1} OF 3',
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF135A5B),
                        ),
                      ),
                      Text(
                        cubit.currentPage == 0
                            ? 'Basic Information'
                            : cubit.currentPage == 1
                            ? 'Pricing & Rental Period'
                            : 'Final Details',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: Colors.black87,
                        ),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20.0),
                  child: Row(
                    children: List.generate(3, (index) {
                      return Expanded(
                        child: Container(
                          height: 6,
                          margin: EdgeInsets.only(right: index == 2 ? 0 : 8),
                          decoration: BoxDecoration(
                            color: index <= cubit.currentPage
                                ? const Color(0xFF1DA5A6)
                                : Colors.grey.shade200,
                            borderRadius: BorderRadius.circular(3),
                          ),
                        ),
                      );
                    }),
                  ),
                ),
                const SizedBox(height: 10),
                Expanded(
                  child: PageView(
                    controller: _pageController,
                    physics: const NeverScrollableScrollPhysics(),
                    children: [
                      Step1BasicInfoScreen(cubit: cubit),
                      Step2PricingScreen(cubit: cubit),
                      Step3LocationScreen(cubit: cubit),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

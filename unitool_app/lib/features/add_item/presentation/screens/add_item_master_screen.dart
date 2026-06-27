import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:remixicon/remixicon.dart';
import 'package:unitool_app/core/di/dependency_injection.dart';
import 'package:unitool_app/core/helpers/success_dialog.dart';
import 'package:unitool_app/core/helpers/error_dialog.dart';
import 'package:unitool_app/features/home/data/models/home_tool_model.dart';
import '../cubit/add_item_cubit.dart';
import 'step1_basic_info_screen.dart';
import 'step2_pricing_screen.dart';
import 'step3_location_screen.dart';

class AddItemMasterScreen extends StatefulWidget {
  const AddItemMasterScreen({super.key, this.editTool});

  final ToolModel? editTool;

  @override
  State<AddItemMasterScreen> createState() => _AddItemMasterScreenState();
}

class _AddItemMasterScreenState extends State<AddItemMasterScreen> {
  final PageController _pageController = PageController();
  String? _selectedListingType;

  @override
  void initState() {
    super.initState();
    final tool = widget.editTool;
    if (tool != null) {
      _selectedListingType = tool.isForRent ? 'rent' : 'sale';
    }
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) {
        final cubit = AddItemCubit(
          repository: DependencyInjection.addItemRepository,
          editingItemId: widget.editTool?.id,
        );
        final tool = widget.editTool;
        if (tool != null) {
          cubit.loadFromTool(
            itemId: tool.id,
            title: tool.title,
            category: tool.category,
            description: tool.description,
            condition: tool.condition,
            price: tool.price,
            deposit: tool.deposit,
            rentalPeriod: tool.rentalPeriod,
            listingType: tool.listingType,
            availabilityDate: tool.availabilityDate,
            location: tool.location,
            latitude: tool.latitude,
            longitude: tool.longitude,
            imageUrls: tool.imagePaths.isNotEmpty
                ? tool.imagePaths
                : [tool.imageUrl],
          );
          cubit.setListingType(tool.listingType);
        }
        return cubit;
      },
      child: Builder(
        builder: (context) {
          return Scaffold(
            backgroundColor: const Color(0xFFF8FBFB),
            appBar: AppBar(
              backgroundColor: Colors.transparent,
              elevation: 0,
              leading: BlocBuilder<AddItemCubit, AddItemState>(
                builder: (context, state) {
                  final cubit = context.read<AddItemCubit>();
                  final isLoading = state is AddItemLoading;
                  return IconButton(
                    icon: const Icon(
                      Remix.arrow_left_s_line,
                      color: Color(0xFF135A5B),
                    ),
                    onPressed: isLoading
                        ? null
                        : () {
                            if (cubit.currentPage > 0) {
                              cubit.changePage(cubit.currentPage - 1);
                            } else {
                              Navigator.pop(context);
                            }
                          },
                  );
                },
              ),
              title: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.editTool == null
                        ? 'List a New Item'
                        : 'Edit Item',
                    style: const TextStyle(
                      color: Color(0xFF135A5B),
                      fontWeight: FontWeight.bold,
                      fontSize: 18,
                    ),
                  ),
                  const Text(
                    'UniTool Student Marketplace',
                    style: TextStyle(color: Colors.grey, fontSize: 11),
                  ),
                ],
              ),
            ),
            body: _selectedListingType == null
                ? _ListingTypeChooser(
                    onSelected: (type) {
                      context.read<AddItemCubit>().setListingType(type);
                      setState(() => _selectedListingType = type);
                    },
                  )
                : BlocConsumer<AddItemCubit, AddItemState>(
                    listener: (context, state) {
                      if (state is AddItemPageChanged) {
                        _pageController.animateToPage(
                          state.currentPage,
                          duration: const Duration(milliseconds: 300),
                          curve: Curves.easeInOut,
                        );
                      } else if (state is AddItemSuccess) {
                        showSuccessDialog(
                          context,
                          title: widget.editTool == null
                              ? 'Item Listed Successfully!'
                              : 'Item Updated Successfully!',
                          message: widget.editTool == null
                              ? 'Your item has been listed on UniTool. You can view it in My Tools.'
                              : 'Your item changes have been saved.',
                          buttonText: 'Continue',
                          onPressed: () {
                            Navigator.pop(context, true);
                            Navigator.pop(context);
                          },
                        );
                      } else if (state is AddItemError) {
                        showErrorDialog(
                          context,

                          title: 'Failed to List Item',
                          message: state.message,
                          buttonText: 'Try Again',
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
                            padding: const EdgeInsets.symmetric(
                              horizontal: 20.0,
                            ),
                            child: Row(
                              children: List.generate(3, (index) {
                                return Expanded(
                                  child: Container(
                                    height: 6,
                                    margin: EdgeInsets.only(
                                      right: index == 2 ? 0 : 8,
                                    ),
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
          );
        },
      ),
    );
  }
}

class _ListingTypeChooser extends StatelessWidget {
  const _ListingTypeChooser({required this.onSelected});

  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'What would you like to create?',
            style: TextStyle(
              color: Color(0xFF135A5B),
              fontSize: 24,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            'Choose the listing type so UniTool can show the right fields.',
            style: TextStyle(color: Colors.grey.shade700),
          ),
          const SizedBox(height: 28),
          _ListingTypeCard(
            icon: Remix.calendar_check_line,
            title: 'For Rent',
            subtitle: 'Set rental price, duration, availability, and deposit.',
            onTap: () => onSelected('rent'),
          ),
          const SizedBox(height: 14),
          _ListingTypeCard(
            icon: Remix.shopping_bag_3_line,
            title: 'For Sale',
            subtitle: 'Set a sale price, condition, quantity-ready details.',
            onTap: () => onSelected('sale'),
          ),
        ],
      ),
    );
  }
}

class _ListingTypeCard extends StatelessWidget {
  const _ListingTypeCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: const Color(0xFF1DA5A6).withOpacity(0.2)),
        ),
        child: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: const Color(0xFFE8F6F6),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(icon, color: const Color(0xFF1DA5A6)),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(subtitle, style: TextStyle(color: Colors.grey.shade700)),
                ],
              ),
            ),
            const Icon(Remix.arrow_right_s_line, color: Color(0xFF1DA5A6)),
          ],
        ),
      ),
    );
  }
}

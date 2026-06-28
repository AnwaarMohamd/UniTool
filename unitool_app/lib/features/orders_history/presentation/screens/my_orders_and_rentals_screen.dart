// lib/features/orders_history/presentation/screens/my_orders_and_rentals_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:remixicon/remixicon.dart';
import 'package:shimmer/shimmer.dart';
import 'package:unitool_app/core/helpers/error_dialog.dart';
import 'package:unitool_app/core/helpers/success_dialog.dart';
import 'package:unitool_app/features/checkout/presentation/widgets/rent_period_popup.dart';
import 'package:unitool_app/features/orders_history/widgets/empty_orders_view.dart';
import 'package:unitool_app/features/orders_history/widgets/order_item_card.dart';
import 'package:unitool_app/features/orders_history/widgets/orders_tab_bar.dart';

import '../../data/models/order_item_model.dart';
import '../../data/repos/orders_history_repository.dart';
import '../cubit/orders_history_cubit.dart';
import '../cubit/orders_history_state.dart';

class MyOrdersAndRentalsScreen extends StatefulWidget {
  const MyOrdersAndRentalsScreen({super.key, this.isEmbedded = false});

  final bool isEmbedded;

  @override
  State<MyOrdersAndRentalsScreen> createState() =>
      _MyOrdersAndRentalsScreenState();
}

class _MyOrdersAndRentalsScreenState extends State<MyOrdersAndRentalsScreen> {
  late final PageController _pageController;
  late final OrdersHistoryRepository _repository;
  int _activeTab = 0;

  @override
  void initState() {
    super.initState();
    _pageController = PageController(initialPage: 0);
    _repository = OrdersHistoryRepository();
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _onTabChanged(int index) {
    setState(() => _activeTab = index);
    _pageController.animateToPage(
      index,
      duration: const Duration(milliseconds: 260),
      curve: Curves.easeOutCubic,
    );
  }

  Future<void> _openItemDetails(
    BuildContext context,
    OrderItemModel item,
  ) async {
    try {
      showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (_) => const Center(child: CircularProgressIndicator()),
      );
      final tool = await context.read<OrdersHistoryCubit>().fetchToolById(
        item.itemId,
      );
      if (!context.mounted) return;
      Navigator.pop(context);
      Navigator.pushNamed(context, '/productDetails', arguments: tool);
    } catch (error) {
      if (!context.mounted) return;
      Navigator.pop(context);
      showErrorDialog(
        context,
        title: 'Item Unavailable',
        message: error.toString().replaceFirst('Exception: ', ''),
      );
    }
  }

  Future<void> _returnItem(BuildContext context, OrderItemModel item) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Return Item'),
        content: Text(
          'Return "${item.title}" now? It will become available for others to rent.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Return Item'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;

    try {
      await context.read<OrdersHistoryCubit>().returnRental(item.id);
      if (!context.mounted) return;
      showSuccessDialog(
        context,
        title: 'Item Returned',
        message:
            '"${item.title}" has been returned successfully.\nIt is now available for others to rent.',
        buttonText: 'OK',
      );
    } catch (error) {
      if (!context.mounted) return;
      showErrorDialog(
        context,
        title: 'Return Failed',
        message: error.toString().replaceFirst('Exception: ', ''),
      );
    }
  }

  Future<void> _removeRentalFromHistory(
    BuildContext context,
    OrderItemModel item,
  ) async {
    try {
      await context.read<OrdersHistoryCubit>().removeRentalFromHistory(item.id);
      if (!context.mounted) return;
      showSuccessDialog(
        context,
        title: 'Removed',
        message: '"${item.title}" was removed from your rental history.',
        buttonText: 'OK',
      );
    } catch (error) {
      if (!context.mounted) return;
      showErrorDialog(
        context,
        title: 'Remove Failed',
        message: error.toString().replaceFirst('Exception: ', ''),
      );
    }
  }

  Future<void> _rentAgain(BuildContext context, OrderItemModel item) async {
    try {
      showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (_) => const Center(child: CircularProgressIndicator()),
      );
      final tool = await context.read<OrdersHistoryCubit>().fetchToolById(
        item.itemId,
      );
      if (!context.mounted) return;
      Navigator.pop(context);
      showRentPeriodPopup(context, tool);
    } catch (error) {
      if (!context.mounted) return;
      Navigator.pop(context);
      showErrorDialog(
        context,
        title: 'Cannot Rent Again',
        message: error.toString().replaceFirst('Exception: ', ''),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) {
        final cubit = OrdersHistoryCubit(_repository)..loadOrdersHistory();
        OrdersHistoryCubit.onOrdersChanged = cubit.loadOrdersHistory;
        return cubit;
      },
      child: Scaffold(
        backgroundColor: const Color(0xFFF7FAFA),
        appBar: AppBar(
          automaticallyImplyLeading: !widget.isEmbedded,
          title: const Text(
            'Orders & Rentals',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 20),
          ),
          centerTitle: true,
          elevation: 0,
          backgroundColor: const Color(0xFFF7FAFA),
          foregroundColor: Colors.black87,
        ),
        body: BlocBuilder<OrdersHistoryCubit, OrdersHistoryState>(
          builder: (context, state) {
            if (state is OrdersHistoryLoading ||
                state is OrdersHistoryInitial) {
              return const _OrdersShimmer();
            }

            if (state is OrdersHistoryError) {
              return _ErrorState(
                message: state.message,
                onRetry: () =>
                    context.read<OrdersHistoryCubit>().loadOrdersHistory(),
              );
            }

            if (state is OrdersHistoryLoaded) {
              return Column(
                children: [
                  OrdersTabBar(
                    currentIndex: _activeTab,
                    onTabSelected: _onTabChanged,
                  ),
                  Expanded(
                    child: PageView(
                      controller: _pageController,
                      onPageChanged: (index) =>
                          setState(() => _activeTab = index),
                      children: [
                        _OrdersList(
                          items: state.rentedItems,
                          onItemTap: (item) => _openItemDetails(context, item),
                          onRentAgain: (item) => _rentAgain(context, item),
                          onReturnItem: (item) => _returnItem(context, item),
                          onRemoveFromHistory: (item) =>
                              _removeRentalFromHistory(context, item),
                          emptyTitle: 'No rentals yet',
                          emptySubtitle:
                              'Your active and completed rentals will appear here after you rent an item.',
                          emptyIcon: Remix.tools_line,
                        ),
                        _OrdersList(
                          items: state.purchasedItems,
                          onItemTap: (item) => _openItemDetails(context, item),
                          onRentAgain: null,
                          emptyTitle: 'No shopping items yet',
                          emptySubtitle:
                              'Items you buy from other students will appear here.',
                          emptyIcon: Remix.shopping_bag_3_line,
                        ),
                      ],
                    ),
                  ),
                ],
              );
            }

            return const SizedBox.shrink();
          },
        ),
      ),
    );
  }
}

class _OrdersList extends StatelessWidget {
  const _OrdersList({
    required this.items,
    required this.onItemTap,
    required this.onRentAgain,
    this.onReturnItem,
    this.onRemoveFromHistory,
    required this.emptyTitle,
    required this.emptySubtitle,
    required this.emptyIcon,
  });

  final List<OrderItemModel> items;
  final ValueChanged<OrderItemModel> onItemTap;
  final ValueChanged<OrderItemModel>? onRentAgain;
  final ValueChanged<OrderItemModel>? onReturnItem;
  final ValueChanged<OrderItemModel>? onRemoveFromHistory;
  final String emptyTitle;
  final String emptySubtitle;
  final IconData emptyIcon;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) {
      return EmptyOrdersView(
        title: emptyTitle,
        subtitle: emptySubtitle,
        icon: emptyIcon,
      );
    }

    return RefreshIndicator(
      onRefresh: () => context.read<OrdersHistoryCubit>().loadOrdersHistory(),
      child: ListView.builder(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
        itemCount: items.length,
        itemBuilder: (context, index) => OrderItemCard(
          item: items[index],
          onTap: () => onItemTap(items[index]),
          onRentAgain: onRentAgain == null
              ? null
              : () => onRentAgain!(items[index]),
          onReturnItem: onReturnItem == null
              ? null
              : () => onReturnItem!(items[index]),
          onRemoveFromHistory: onRemoveFromHistory == null
              ? null
              : () => onRemoveFromHistory!(items[index]),
        ),
      ),
    );
  }
}

class _OrdersShimmer extends StatelessWidget {
  const _OrdersShimmer();

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          height: 54,
          margin: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
          ),
        ),
        Expanded(
          child: Shimmer.fromColors(
            baseColor: const Color(0xFFE7ECEE),
            highlightColor: Colors.white,
            child: ListView.builder(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
              itemCount: 6,
              itemBuilder: (context, index) => Container(
                height: 104,
                margin: const EdgeInsets.only(bottom: 14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _ErrorState extends StatelessWidget {
  const _ErrorState({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline, size: 42, color: Color(0xFFB42318)),
            const SizedBox(height: 12),
            const Text(
              'Could not load your orders',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(
              message,
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey.shade600, height: 1.4),
            ),
            const SizedBox(height: 18),
            ElevatedButton(
              onPressed: onRetry,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF1D5C77),
                foregroundColor: Colors.white,
                elevation: 0,
              ),
              child: const Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }
}

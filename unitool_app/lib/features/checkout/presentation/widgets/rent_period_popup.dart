// lib/features/checkout/presentation/widgets/rent_period_popup.dart
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'package:remixicon/remixicon.dart';

import '../../../../core/helpers/error_dialog.dart';
import '../../../../core/helpers/success_dialog.dart';
import '../../../home/data/models/home_tool_model.dart';
import '../../../home/presentation/cubit/home_cubit.dart';
import '../../../messaging/data/conversation_model.dart';
import '../../../messaging/data/messaging_repository.dart';
import '../../../messaging/presentation/chat_screen.dart';
import '../../../orders_history/presentation/cubit/orders_history_cubit.dart';
import '../../../profile/presentation/cubit/profile_cubit.dart';
import '../../data/models/rental_request_model.dart';
import '../../data/repos/checkout_repository.dart';
import '../cubit/checkout_cubit.dart';
import '../cubit/checkout_state.dart';
import '../screens/stripe_checkout_screen.dart';

void showRentPeriodPopup(
  BuildContext context,
  ToolModel tool, {
  VoidCallback? onTransactionComplete,
}) {
  showDialog(
    context: context,
    barrierDismissible: true,
    builder: (dialogContext) {
      return BlocProvider(
        create: (_) => CheckoutCubit(CheckoutRepository()),
        child: BlocConsumer<CheckoutCubit, CheckoutState>(
          listener: (context, state) {
            if (state is CheckoutPaymentSuccess) {
              Navigator.pop(dialogContext);
              showSuccessDialog(
                context,
                title: 'Rental Confirmed',
                message:
                    'Your rental request for ${tool.title} was saved successfully.',
                buttonText: 'Great',
              );
            } else if (state is CheckoutPaymentError) {
              showErrorDialog(
                context,
                title: 'Checkout Error',
                message: state.message,
              );
            }
          },
          builder: (context, state) {
            final cubit = context.read<CheckoutCubit>();
            final calculation = state is CheckoutPriceCalculated
                ? state
                : cubit.lastCalculation;
            final rentalCost = calculation?.rentalPrice ?? 0.0;
            final deposit = calculation?.securityDeposit ?? tool.deposit;
            final totalDue = calculation?.totalPrice ?? deposit;
            final canConfirm = calculation != null && rentalCost > 0;
            final isLoading = state is CheckoutPaymentLoading;

            return Dialog(
              insetPadding: const EdgeInsets.symmetric(
                horizontal: 18,
                vertical: 24,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(22),
              ),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 440),
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _PopupHeader(
                        tool: tool,
                        onClose: () => Navigator.pop(dialogContext),
                      ),
                      const SizedBox(height: 18),
                      _PricePill(tool: tool),
                      const SizedBox(height: 18),
                      _DateField(
                        label: 'Start Date',
                        selectedDate: cubit.selectedStartDate,
                        onTap: () async {
                          final now = DateTime.now();
                          final firstDate = _dateOnly(
                            tool.availabilityDate ?? now,
                          );
                          final picked = await showDatePicker(
                            context: context,
                            initialDate: firstDate.isAfter(now)
                                ? firstDate
                                : now,
                            firstDate: firstDate.isAfter(now) ? firstDate : now,
                            lastDate: now.add(const Duration(days: 365)),
                          );
                          if (picked == null) return;
                          cubit.selectedStartDate = picked;
                          if (cubit.selectedEndDate != null &&
                              cubit.selectedEndDate!.isBefore(picked)) {
                            cubit.selectedEndDate = null;
                          }
                          cubit.calculateRentalPrice(tool);
                        },
                      ),
                      const SizedBox(height: 14),
                      _DateField(
                        label: 'End Date',
                        selectedDate: cubit.selectedEndDate,
                        onTap: () async {
                          final now = DateTime.now();
                          final firstDate = cubit.selectedStartDate ?? now;
                          final picked = await showDatePicker(
                            context: context,
                            initialDate: firstDate,
                            firstDate: firstDate,
                            lastDate: now.add(const Duration(days: 365)),
                          );
                          if (picked == null) return;
                          cubit.selectedEndDate = picked;
                          cubit.calculateRentalPrice(tool);
                        },
                      ),
                      const SizedBox(height: 18),
                      _SummaryBox(
                        calculation: calculation,
                        rentalCost: rentalCost,
                        deposit: deposit,
                        totalDue: totalDue,
                      ),
                      const SizedBox(height: 18),
                      SizedBox(
                        width: double.infinity,
                        height: 52,
                        child: ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF1D5C77),
                            disabledBackgroundColor: Colors.grey.shade300,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                            elevation: 0,
                          ),
                          onPressed: !canConfirm || isLoading
                              ? null
                              : () async {
                                  final request = RentalRequestModel(
                                    toolId: tool.id,
                                    startDate: cubit.selectedStartDate!,
                                    endDate: cubit.selectedEndDate!,
                                    totalAmount: rentalCost,
                                    securityDeposit: tool.deposit,
                                  );
                                  final result =
                                      await Navigator.push<
                                        CheckoutTransactionResult
                                      >(
                                        context,
                                        MaterialPageRoute(
                                          builder: (_) => StripeCheckoutScreen(
                                            isPurchase: false,
                                            tool: tool,
                                            rentalRequest: request,
                                            totalDue: totalDue,
                                          ),
                                        ),
                                      );
                                  if (result == null) return;
                                  onTransactionComplete?.call();
                                  _refreshMarketplaceAfterTransaction();
                                  if (!dialogContext.mounted) return;
                                  Navigator.pop(dialogContext);
                                  showSuccessDialog(
                                    dialogContext,
                                    title: 'Rental Confirmed',
                                    message:
                                        'Your payment is complete and ${tool.title} is now reserved.',
                                    buttonText: 'Message Owner',
                                    onPressed: () async {
                                      debugPrint(
                                        '[MessageOwner][rental] button pressed: toolId=${tool.id}, '
                                        'ownerId=${tool.ownerId}, transactionId=${result.transactionId}',
                                      );
                                      try {
                                        debugPrint(
                                          '[MessageOwner][rental] calling getOrCreateConversationWith',
                                        );
                                        final conversationId =
                                            await MessagingRepository()
                                                .getOrCreateConversationWith(
                                                  otherUserId: tool.ownerId!,
                                                  rentalId:
                                                      result.transactionId,
                                                  conversationType:
                                                      'marketplace',
                                                  createPaymentWelcomeMessage:
                                                      true,
                                                  paymentItemName: tool.title,
                                                  paymentTotal: totalDue,
                                                );
                                        debugPrint(
                                          '[MessageOwner][rental] getOrCreateConversationWith returned conversationId=$conversationId',
                                        );
                                        if (!context.mounted) {
                                          debugPrint(
                                            '[MessageOwner][rental] navigation stopped: context is not mounted after conversationId=$conversationId',
                                          );
                                          return;
                                        }
                                        debugPrint(
                                          '[MessageOwner][rental] closing success dialog before Navigator.push',
                                        );
                                        Navigator.pop(context);
                                        debugPrint(
                                          '[MessageOwner][rental] Navigator.push(ChatScreen) starting: conversationId=$conversationId',
                                        );
                                        Navigator.push(
                                          context,
                                          MaterialPageRoute(
                                            builder: (_) => ChatScreen(
                                              conversationId: conversationId,
                                              title: tool.ownerName,
                                              productInfo: ProductChatInfo(
                                                productName: tool.title,
                                                productPrice: tool.price,
                                                productImage: tool.imageUrl,
                                                sellerName: tool.ownerName,
                                                offerType: 'Rental',
                                              ),
                                              paymentSuccessful: true,
                                            ),
                                          ),
                                        );
                                        debugPrint(
                                          '[MessageOwner][rental] Navigator.push(ChatScreen) invoked: conversationId=$conversationId',
                                        );
                                      } catch (error) {
                                        debugPrint(
                                          '[MessageOwner][rental] navigation stopped: error before Navigator.push: $error',
                                        );
                                        if (!context.mounted) {
                                          debugPrint(
                                            '[MessageOwner][rental] cannot show chat error dialog: context is not mounted',
                                          );
                                          return;
                                        }
                                        showErrorDialog(
                                          context,
                                          title: 'Chat Could Not Open',
                                          message: error
                                              .toString()
                                              .replaceFirst('Exception: ', ''),
                                        );
                                      }
                                    },
                                  );
                                },
                          icon: isLoading
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    color: Colors.white,
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Icon(
                                  Remix.checkbox_circle_fill,
                                  color: Colors.white,
                                ),
                          label: Text(
                            isLoading
                                ? 'Confirming...'
                                : 'Continue to Payment - EGP ${totalDue.toStringAsFixed(2)}',
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      );
    },
  );
}

void _refreshMarketplaceAfterTransaction() {
  HomeCubit.onMarketplaceChanged?.call();
  OrdersHistoryCubit.onOrdersChanged?.call();
  ProfileCubit.onDashboardChanged?.call();
}

DateTime _dateOnly(DateTime date) => DateTime(date.year, date.month, date.day);

class _PopupHeader extends StatelessWidget {
  const _PopupHeader({required this.tool, required this.onClose});

  final ToolModel tool;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: Image.network(
            tool.imageUrl,
            width: 64,
            height: 64,
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => Container(
              width: 64,
              height: 64,
              color: Colors.grey.shade100,
              child: const Icon(Remix.image_line),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Rent This Item',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 4),
              Text(
                tool.title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 2),
              Text(
                tool.category,
                style: TextStyle(color: Colors.grey.shade600),
              ),
            ],
          ),
        ),
        IconButton(
          onPressed: onClose,
          icon: const Icon(Remix.close_line),
          tooltip: 'Close',
        ),
      ],
    );
  }
}

class _PricePill extends StatelessWidget {
  const _PricePill({required this.tool});

  final ToolModel tool;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: const Color(0xFFEFF8F7),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          const Icon(Remix.bank_card_line, color: Color(0xFF1DA5A6)),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'EGP ${tool.price.toStringAsFixed(2)} ${tool.rentalPeriod}',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }
}

class _DateField extends StatelessWidget {
  const _DateField({
    required this.label,
    required this.selectedDate,
    required this.onTap,
  });

  final String label;
  final DateTime? selectedDate;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontWeight: FontWeight.w700)),
        const SizedBox(height: 8),
        InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
            decoration: BoxDecoration(
              color: const Color(0xFFF5F7F8),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.grey.shade200),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  selectedDate == null
                      ? 'Select date'
                      : DateFormat('dd MMM yyyy').format(selectedDate!),
                  style: TextStyle(
                    color: selectedDate == null
                        ? Colors.grey.shade500
                        : Colors.black87,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const Icon(Remix.calendar_line, color: Color(0xFF1D5C77)),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _SummaryBox extends StatelessWidget {
  const _SummaryBox({
    required this.calculation,
    required this.rentalCost,
    required this.deposit,
    required this.totalDue,
  });

  final CheckoutPriceCalculated? calculation;
  final double rentalCost;
  final double deposit;
  final double totalDue;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        children: [
          _SummaryRow(
            label: calculation == null
                ? 'Rental period'
                : '${calculation!.units} ${calculation!.unitLabel} selected',
            value: calculation == null
                ? 'Choose dates'
                : '${calculation!.totalDays} calendar day(s)',
          ),
          const SizedBox(height: 10),
          _SummaryRow(
            label: 'Estimated rental',
            value: 'EGP ${rentalCost.toStringAsFixed(2)}',
          ),
          const SizedBox(height: 10),
          _SummaryRow(
            label: 'Security deposit',
            value: 'EGP ${deposit.toStringAsFixed(2)}',
          ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 12),
            child: Divider(height: 1),
          ),
          _SummaryRow(
            label: 'Total due',
            value: 'EGP ${totalDue.toStringAsFixed(2)}',
            isStrong: true,
          ),
        ],
      ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow({
    required this.label,
    required this.value,
    this.isStrong = false,
  });

  final String label;
  final String value;
  final bool isStrong;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Text(
            label,
            style: TextStyle(
              color: isStrong ? Colors.black87 : Colors.grey.shade600,
              fontWeight: isStrong ? FontWeight.bold : FontWeight.w500,
            ),
          ),
        ),
        const SizedBox(width: 12),
        Text(
          value,
          style: TextStyle(
            color: isStrong ? const Color(0xFF1D5C77) : Colors.black87,
            fontWeight: isStrong ? FontWeight.bold : FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

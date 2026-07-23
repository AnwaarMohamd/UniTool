// lib/features/checkout/presentation/widgets/purchase_confirm_popup.dart
import 'package:flutter/material.dart';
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
import '../../data/repos/checkout_repository.dart';
import '../screens/stripe_checkout_screen.dart';

void showPurchaseConfirmPopup(
  BuildContext context,
  ToolModel tool, {
  VoidCallback? onTransactionComplete,
}) {
  final totalPrice = tool.price;
  showDialog(
    context: context,
    barrierDismissible: true,
    builder: (dialogContext) {
      return Dialog(
        insetPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 24),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildHeader(context, dialogContext, tool),
                const SizedBox(height: 18),
                _buildPricePill(totalPrice),
                const SizedBox(height: 18),
                _buildSummaryBox(totalPrice),
                const SizedBox(height: 20),
                _buildConfirmButton(
                  context,
                  dialogContext,
                  tool,
                  totalPrice,
                  onTransactionComplete,
                ),
              ],
            ),
          ),
        ),
      );
    },
  );
}

Widget _buildHeader(
  BuildContext context,
  BuildContext dialogContext,
  ToolModel tool,
) {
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
              'Purchase Item',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 4),
            Text(
              tool.title,
              style: TextStyle(fontSize: 14, color: Colors.grey.shade600),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
      IconButton(
        icon: const Icon(Remix.close_line, size: 20),
        onPressed: () => Navigator.pop(dialogContext),
        padding: EdgeInsets.zero,
        constraints: const BoxConstraints(),
        style: IconButton.styleFrom(
          minimumSize: const Size(32, 32),
          backgroundColor: Colors.grey.shade100,
        ),
      ),
    ],
  );
}

Widget _buildPricePill(double totalPrice) {
  return Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
    decoration: BoxDecoration(
      color: const Color(0xFFF0F7FF),
      borderRadius: BorderRadius.circular(20),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Icon(Remix.price_tag_3_line, size: 16, color: Color(0xFF1D5C77)),
        const SizedBox(width: 6),
        Text(
          'EGP ${totalPrice.toStringAsFixed(2)}',
          style: const TextStyle(
            color: Color(0xFF1D5C77),
            fontWeight: FontWeight.bold,
            fontSize: 20,
          ),
        ),
      ],
    ),
  );
}

Widget _buildSummaryBox(double totalPrice) {
  return Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: Colors.grey.shade200),
    ),
    child: Column(
      children: [
        _buildSummaryRow('Item price', 'EGP ${totalPrice.toStringAsFixed(2)}'),
        const SizedBox(height: 10),
        _buildSummaryRow('Tax & fees', 'EGP 0.00'),
        const Padding(
          padding: EdgeInsets.symmetric(vertical: 12),
          child: Divider(height: 1),
        ),
        _buildSummaryRow(
          'Total due',
          'EGP ${totalPrice.toStringAsFixed(2)}',
          isStrong: true,
        ),
      ],
    ),
  );
}

Widget _buildSummaryRow(String label, String value, {bool isStrong = false}) {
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

Widget _buildConfirmButton(
  BuildContext context,
  BuildContext dialogContext,
  ToolModel tool,
  double totalPrice,
  VoidCallback? onTransactionComplete,
) {
  return SizedBox(
    width: double.infinity,
    child: ElevatedButton(
      onPressed: () async {
        final result = await Navigator.push<CheckoutTransactionResult>(
          context,
          MaterialPageRoute(
            builder: (_) => StripeCheckoutScreen(
              isPurchase: true,
              tool: tool,
              totalDue: tool.price,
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
          title: 'Payment Successful',
          message:
              'Your payment for "${tool.title}" has been completed successfully.',
          buttonText: 'Message Owner',
          onPressed: () async {
            debugPrint(
              '[MessageOwner][purchase] button pressed: toolId=${tool.id}, '
              'ownerId=${tool.ownerId}, transactionId=${result.transactionId}',
            );
            try {
              debugPrint(
                '[MessageOwner][purchase] calling getOrCreateConversationWith',
              );
              final conversationId = await MessagingRepository()
                  .getOrCreateConversationWith(
                    otherUserId: tool.ownerId!,
                    rentalId: result.transactionId,
                    conversationType: 'marketplace',
                    createPaymentWelcomeMessage: true,
                    paymentItemName: tool.title,
                    paymentTotal: totalPrice,
                  );
              debugPrint(
                '[MessageOwner][purchase] getOrCreateConversationWith returned conversationId=$conversationId',
              );
              if (!context.mounted) {
                debugPrint(
                  '[MessageOwner][purchase] navigation stopped: context is not mounted after conversationId=$conversationId',
                );
                return;
              }
              debugPrint(
                '[MessageOwner][purchase] closing success dialog before Navigator.push',
              );
              Navigator.pop(context);
              debugPrint(
                '[MessageOwner][purchase] Navigator.push(ChatScreen) starting: conversationId=$conversationId',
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
                      offerType: 'Sale',
                    ),
                    paymentSuccessful: true,
                  ),
                ),
              );
              debugPrint(
                '[MessageOwner][purchase] Navigator.push(ChatScreen) invoked: conversationId=$conversationId',
              );
            } catch (error) {
              debugPrint(
                '[MessageOwner][purchase] navigation stopped: error before Navigator.push: $error',
              );
              if (!context.mounted) {
                debugPrint(
                  '[MessageOwner][purchase] cannot show chat error dialog: context is not mounted',
                );
                return;
              }
              showErrorDialog(
                context,
                title: 'Chat Could Not Open',
                message: error.toString().replaceFirst('Exception: ', ''),
              );
            }
          },
        );
      },
      style: ElevatedButton.styleFrom(
        backgroundColor: const Color(0xFF1D5C77),
        disabledBackgroundColor: Colors.grey.shade300,
        elevation: 0,
        padding: const EdgeInsets.symmetric(vertical: 16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      child: const Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Remix.checkbox_circle_fill, color: Colors.white),
          SizedBox(width: 8),
          Text(
            'Confirm Purchase',
            style: TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
              fontSize: 15,
            ),
          ),
        ],
      ),
    ),
  );
}

void _refreshMarketplaceAfterTransaction() {
  HomeCubit.onMarketplaceChanged?.call();
  OrdersHistoryCubit.onOrdersChanged?.call();
  ProfileCubit.onDashboardChanged?.call();
}

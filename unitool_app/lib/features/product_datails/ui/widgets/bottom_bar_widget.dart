import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:remixicon/remixicon.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:unitool_app/core/theme/app_color.dart';
import 'package:unitool_app/features/checkout/data/repos/checkout_repository.dart';
import 'package:unitool_app/features/checkout/presentation/widgets/rent_period_popup.dart';
import 'package:unitool_app/features/home/data/models/home_tool_model.dart';
import 'package:unitool_app/features/messaging/presentation/chat_screen.dart';
import 'package:unitool_app/features/product_datails/data/rental_status_repository.dart';

class BottomBarWidget extends StatefulWidget {
  const BottomBarWidget({super.key, required this.tool});

  final ToolModel tool;

  @override
  State<BottomBarWidget> createState() => _BottomBarWidgetState();
}

class _BottomBarWidgetState extends State<BottomBarWidget> {
  final _checkoutRepository = CheckoutRepository();
  final _rentalStatusRepository = RentalStatusRepository();
  CheckoutTransactionResult? _lastTransaction;
  bool _isBuying = false;
  DateTime? _rentedUntilDate;
  bool _loadingRentalStatus = true;

  ToolModel get tool => widget.tool;

  @override
  void initState() {
    super.initState();
    _loadRentalStatus();
  }

  Future<void> _loadRentalStatus() async {
    if (!tool.isForRent) {
      if (mounted) setState(() => _loadingRentalStatus = false);
      return;
    }
    try {
      final endDate = await _rentalStatusRepository.fetchActiveRentalEndDate(
        tool.id,
      );
      if (!mounted) return;
      setState(() {
        _rentedUntilDate = endDate;
        _loadingRentalStatus = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loadingRentalStatus = false);
    }
  }

  bool get _isCurrentlyRented =>
      tool.isForRent && (!tool.available || _rentedUntilDate != null);

  Future<void> _buyNow() async {
    if (_isBuying || !tool.available) return;
    HapticFeedback.mediumImpact();
    setState(() => _isBuying = true);
    try {
      final email = Supabase.instance.client.auth.currentUser?.email ?? '';
      final result = await _checkoutRepository.processPurchase(
        tool: tool,
        userEmail: email,
      );
      if (!mounted) return;
      setState(() => _lastTransaction = result);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('${tool.title} purchased successfully.'),
          action: SnackBarAction(label: 'Message Seller', onPressed: _openChat),
        ),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error.toString())),
      );
    } finally {
      if (mounted) setState(() => _isBuying = false);
    }
  }

  void _openChat() {
    final transaction = _lastTransaction;
    if (transaction == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            tool.isForRent
                ? 'Complete a rental before messaging the owner.'
                : 'Complete a purchase before messaging the seller.',
          ),
        ),
      );
      return;
    }
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ChatScreen(
          conversationId: transaction.conversationId,
          title: tool.ownerName,
        ),
      ),
    );
  }

  String _rentedUntilLabel() {
    if (_rentedUntilDate == null) return 'Rented';
    return 'Rented until ${DateFormat('MMM d, yyyy').format(_rentedUntilDate!)}';
  }

  @override
  Widget build(BuildContext context) {
    final primaryLabel = tool.isForRent ? 'Rent Now' : 'Buy Now';
    final showRentedStatus = tool.isForRent && _isCurrentlyRented;

    return Positioned(
      bottom: 0,
      left: 0,
      right: 0,
      child: ClipRRect(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
          child: Container(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.75),
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(28),
              ),
              border: Border.all(color: Colors.white.withOpacity(0.4)),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.06),
                  blurRadius: 30,
                  offset: const Offset(0, -8),
                ),
              ],
            ),
            child: SafeArea(
              top: false,
              child: Row(
                children: [
                  _iconButton(icon: Remix.chat_1_line, onTap: _openChat),
                  const SizedBox(width: 12),
                  Expanded(
                    child: OutlinedButton(
                      onPressed: _lastTransaction == null ? null : _openChat,
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        side: BorderSide(
                          color: AppColors.primary.withOpacity(0.6),
                          width: 1.4,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      child: Text(
                        tool.isForRent ? 'Message Owner' : 'Message Seller',
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: showRentedStatus
                        ? Container(
                            alignment: Alignment.center,
                            padding: const EdgeInsets.symmetric(
                              vertical: 14,
                              horizontal: 10,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.orange.shade50,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: Colors.orange.shade200),
                            ),
                            child: Text(
                              _loadingRentalStatus
                                  ? 'Checking availability...'
                                  : _rentedUntilLabel(),
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: Colors.orange.shade900,
                                fontWeight: FontWeight.w700,
                                fontSize: 13,
                              ),
                            ),
                          )
                        : ElevatedButton(
                            onPressed: tool.available
                                ? tool.isForRent
                                    ? () {
                                        HapticFeedback.mediumImpact();
                                        showRentPeriodPopup(context, tool);
                                      }
                                    : _buyNow
                                : null,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.primary,
                              disabledBackgroundColor: Colors.grey.shade300,
                              elevation: 0,
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                            ),
                            child: Text(
                              _isBuying
                                  ? 'Buying...'
                                  : tool.available
                                      ? primaryLabel
                                      : 'Unavailable',
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 14,
                              ),
                            ),
                          ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _iconButton({required IconData icon, required VoidCallback onTap}) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.9),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: IconButton(
        icon: Icon(icon, size: 22, color: Colors.black87),
        onPressed: onTap,
      ),
    );
  }
}

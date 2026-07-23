import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:unitool_app/core/theme/app_color.dart';
import 'package:unitool_app/features/checkout/presentation/widgets/rent_period_popup.dart';
import 'package:unitool_app/features/checkout/presentation/widgets/purchase_confirm_popup.dart';
import 'package:unitool_app/features/home/data/models/home_tool_model.dart';
import 'package:unitool_app/features/product_datails/data/rental_status_repository.dart';

class BottomBarWidget extends StatefulWidget {
  const BottomBarWidget({super.key, required this.tool});

  final ToolModel tool;

  @override
  State<BottomBarWidget> createState() => _BottomBarWidgetState();
}

class _BottomBarWidgetState extends State<BottomBarWidget> {
  final _rentalStatusRepository = RentalStatusRepository();
  DateTime? _rentedUntilDate;
  bool _loadingRentalStatus = true;
  bool _markedUnavailableAfterPayment = false;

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

  bool get _isOwner =>
      tool.ownerId != null &&
      tool.ownerId == Supabase.instance.client.auth.currentUser?.id;

  String _rentedUntilLabel() {
    if (_rentedUntilDate == null) return 'Rented';
    return 'Rented until ${DateFormat('MMM d, yyyy').format(_rentedUntilDate!)}';
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<Map<String, dynamic>>>(
      stream: Supabase.instance.client
          .from('items')
          .stream(primaryKey: ['id'])
          .eq('id', tool.id),
      builder: (context, snapshot) {
        final row = snapshot.data?.isNotEmpty == true
            ? snapshot.data!.first
            : null;
        final isAvailable = row?['available'] == null
            ? tool.available
            : row!['available'] == true;
        return _buildBar(
          context,
          isAvailable && !_markedUnavailableAfterPayment,
        );
      },
    );
  }

  Widget _buildBar(BuildContext context, bool isAvailable) {
    final primaryLabel = tool.isForRent ? 'Rent Now' : 'Buy Now';
    final showRentedStatus =
        !_isOwner &&
        tool.isForRent &&
        (!isAvailable || _rentedUntilDate != null);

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
              color: Colors.white.withValues(alpha: 0.75),
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(28),
              ),
              border: Border.all(color: Colors.white.withValues(alpha: 0.4)),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.06),
                  blurRadius: 30,
                  offset: const Offset(0, -8),
                ),
              ],
            ),
            child: SafeArea(
              top: false,
              child: Row(
                children: [
                  Expanded(
                    child: _isOwner
                        ? ElevatedButton(
                            onPressed: null,
                            style: ElevatedButton.styleFrom(
                              disabledBackgroundColor: AppColors.success
                                  .withValues(alpha: 0.12),
                              disabledForegroundColor: AppColors.success,
                              elevation: 0,
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                            ),
                            child: const Text(
                              'Your Item',
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 14,
                              ),
                            ),
                          )
                        : showRentedStatus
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
                            onPressed: isAvailable
                                ? tool.isForRent
                                      ? () {
                                          HapticFeedback.mediumImpact();
                                          showRentPeriodPopup(
                                            context,
                                            tool,
                                            onTransactionComplete: () {
                                              if (!mounted) return;
                                              setState(() {
                                                _markedUnavailableAfterPayment =
                                                    true;
                                                _loadingRentalStatus = true;
                                              });
                                              _loadRentalStatus();
                                            },
                                          );
                                        }
                                      : () {
                                          HapticFeedback.mediumImpact();
                                          showPurchaseConfirmPopup(
                                            context,
                                            tool,
                                            onTransactionComplete: () {
                                              if (!mounted) return;
                                              setState(() {
                                                _markedUnavailableAfterPayment =
                                                    true;
                                              });
                                            },
                                          );
                                        }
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
                              isAvailable
                                  ? primaryLabel
                                  : tool.isForRent
                                  ? 'Rented'
                                  : 'Sold',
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
}

// lib/features/orders_history/presentation/widgets/order_item_card.dart
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:remixicon/remixicon.dart';
import 'package:unitool_app/core/theme/app_color.dart';
import 'package:unitool_app/features/orders_history/data/models/order_item_model.dart';

class OrderItemCard extends StatelessWidget {
  const OrderItemCard({
    super.key,
    required this.item,
    this.onTap,
    this.onRentAgain,
    this.onReturnItem,
    this.onRemoveFromHistory,
  });

  final OrderItemModel item;
  final VoidCallback? onTap;
  final VoidCallback? onRentAgain;
  final VoidCallback? onReturnItem;
  final VoidCallback? onRemoveFromHistory;

  @override
  Widget build(BuildContext context) {
    final isRent = item.transactionType == 'rent';
    final accent = isRent ? AppColors.primary : const Color(0xFF7C3AED);

    return Material(
      color: Colors.transparent,
      child: Padding(
        padding: const EdgeInsets.only(bottom: 16),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(22),
          child: Ink(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(22),
              boxShadow: [
                BoxShadow(
                  color: accent.withValues(alpha: 0.08),
                  blurRadius: 24,
                  offset: const Offset(0, 12),
                ),
              ],
            ),
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _ItemImage(imageUrl: item.imageUrl, accent: accent),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                _StatusBadge(
                                  label: isRent
                                      ? (item.status ?? 'Rental')
                                      : (item.status ?? 'Bought'),
                                  color: accent,
                                ),
                                const Spacer(),
                                Text(
                                  DateFormat('MMM dd').format(item.date),
                                  style: TextStyle(
                                    color: Colors.grey.shade500,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Text(
                              item.title,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: AppColors.text,
                                fontSize: 16,
                                height: 1.18,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              item.category,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: Colors.grey.shade600,
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 10),
                            Row(
                              children: [
                                Text(
                                  'EGP ${item.price.toStringAsFixed(2)}',
                                  style: const TextStyle(
                                    color: AppColors.text,
                                    fontSize: 15,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                                const Spacer(),
                                Icon(
                                  Remix.arrow_right_s_line,
                                  color: Colors.grey.shade400,
                                  size: 20,
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                if (isRent &&
                    item.rentalStartDate != null &&
                    item.rentalEndDate != null)
                  _RentalTimeline(item: item, accent: accent),
                if (isRent &&
                    (onRentAgain != null ||
                        onReturnItem != null ||
                        onRemoveFromHistory != null))
                  Padding(
                    padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                    child: Column(
                      children: [
                        if (item.isActiveRental && onReturnItem != null)
                          SizedBox(
                            width: double.infinity,
                            child: ElevatedButton.icon(
                              onPressed: onReturnItem,
                              icon: const Icon(
                                Remix.arrow_go_back_line,
                                size: 17,
                              ),
                              label: const Text('Return Item'),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.success,
                                foregroundColor: Colors.white,
                                elevation: 0,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                              ),
                            ),
                          ),
                        if (item.isActiveRental && onReturnItem != null)
                          const SizedBox(height: 10),
                        if (item.isExpiredRental && onRemoveFromHistory != null)
                          SizedBox(
                            width: double.infinity,
                            child: OutlinedButton.icon(
                              onPressed: onRemoveFromHistory,
                              icon: const Icon(
                                Remix.delete_bin_6_line,
                                size: 17,
                              ),
                              label: const Text('Remove from History'),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: AppColors.error,
                                side: BorderSide(
                                  color: AppColors.error.withValues(
                                    alpha: 0.22,
                                  ),
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                              ),
                            ),
                          )
                        else if (onRentAgain != null)
                          Row(
                            children: [
                              Expanded(
                                child: OutlinedButton.icon(
                                  onPressed: onTap,
                                  icon: const Icon(Remix.eye_line, size: 17),
                                  label: const Text('View item'),
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: AppColors.secondary,
                                    side: BorderSide(
                                      color: AppColors.secondary.withValues(
                                        alpha: 0.18,
                                      ),
                                    ),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(14),
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: ElevatedButton.icon(
                                  onPressed: onRentAgain,
                                  icon: const Icon(
                                    Remix.restart_line,
                                    size: 17,
                                  ),
                                  label: const Text('Rent again'),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: accent,
                                    foregroundColor: Colors.white,
                                    elevation: 0,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(14),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ItemImage extends StatelessWidget {
  const _ItemImage({required this.imageUrl, required this.accent});

  final String imageUrl;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(18),
          child: Image.network(
            imageUrl,
            width: 92,
            height: 104,
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) => Container(
              width: 92,
              height: 104,
              color: const Color(0xFFF2F5F6),
              child: const Icon(Remix.image_line),
            ),
          ),
        ),
        Positioned(
          left: 8,
          bottom: 8,
          child: Container(
            height: 26,
            width: 26,
            decoration: BoxDecoration(
              color: accent,
              borderRadius: BorderRadius.circular(9),
            ),
            child: const Icon(
              Remix.flashlight_line,
              color: Colors.white,
              size: 15,
            ),
          ),
        ),
      ],
    );
  }
}

class _RentalTimeline extends StatelessWidget {
  const _RentalTimeline({required this.item, required this.accent});

  final OrderItemModel item;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(12, 0, 12, 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFF5F9F9),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Icon(Remix.calendar_check_line, color: accent, size: 18),
          const SizedBox(width: 9),
          Expanded(
            child: Text(
              '${DateFormat('dd MMM').format(item.rentalStartDate!)} - '
              '${DateFormat('dd MMM yyyy').format(item.rentalEndDate!)}',
              style: const TextStyle(
                color: Color(0xFF34444A),
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          Text(
            _rentalDaysLabel(item.rentalStartDate!, item.rentalEndDate!),
            style: TextStyle(
              color: accent,
              fontSize: 12,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusBadge extends StatelessWidget {
  const _StatusBadge({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label.toUpperCase(),
        style: TextStyle(
          color: color,
          fontSize: 10,
          fontWeight: FontWeight.w900,
        ),
      ),
    );
  }
}

String _rentalDaysLabel(DateTime start, DateTime end) {
  final days = end.difference(start).inDays + 1;
  return days <= 1 ? '1 day' : '$days days';
}

// lib/features/profile/presentation/widgets/profile_stats_dashboard.dart
import 'package:flutter/material.dart';
import 'package:remixicon/remixicon.dart';
import 'package:unitool_app/core/theme/app_color.dart';

class ProfileStatsDashboard extends StatelessWidget {
  const ProfileStatsDashboard({
    super.key,
    required this.itemsListed,
    required this.activeRentals,
    required this.totalEarnings,
    required this.totalSpent,
  });

  final int itemsListed;
  final int activeRentals;
  final double totalEarnings;
  final double totalSpent;

  @override
  Widget build(BuildContext context) {
    final stats = [
      _ProfileStat(
        title: 'Listed',
        value: itemsListed.toString(),
        icon: Remix.archive_stack_line,
        color: AppColors.primary,
      ),
      _ProfileStat(
        title: 'Rentals',
        value: activeRentals.toString(),
        icon: Remix.exchange_funds_line,
        color: const Color(0xFF2563EB),
      ),
      _ProfileStat(
        title: 'Earned',
        value: 'EGP ${totalEarnings.toStringAsFixed(0)}',
        icon: Remix.wallet_3_line,
        color: const Color(0xFF16A34A),
      ),
      _ProfileStat(
        title: 'Spent',
        value: 'EGP ${totalSpent.toStringAsFixed(0)}',
        icon: Remix.bank_card_line,
        color: const Color(0xFF7C3AED),
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final crossAxisCount = width < 340
            ? 1
            : width >= 820
                ? 4
                : 2;
        final childAspectRatio = crossAxisCount == 1
            ? 2.9
            : crossAxisCount == 4
                ? 1.25
                : 1.45;

        return GridView.builder(
          itemCount: stats.length,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: crossAxisCount,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            childAspectRatio: childAspectRatio,
          ),
          itemBuilder: (context, index) {
            final stat = stats[index];
            return _StatCard(stat: stat);
          },
        );
      },
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({required this.stat});

  final _ProfileStat stat;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: stat.color.withValues(alpha: 0.12)),
        boxShadow: [
          BoxShadow(
            color: stat.color.withValues(alpha: 0.07),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Stack(
        children: [
          Positioned(
            right: -10,
            bottom: -12,
            child: Icon(
              stat.icon,
              size: 58,
              color: stat.color.withValues(alpha: 0.08),
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                height: 34,
                width: 34,
                decoration: BoxDecoration(
                  color: stat.color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(stat.icon, color: stat.color, size: 18),
              ),
              const Spacer(),
              Align(
                alignment: Alignment.centerLeft,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    stat.value,
                    maxLines: 1,
                    style: TextStyle(
                      color: stat.color,
                      fontSize: 19,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 3),
              Text(
                stat.title,
                style: TextStyle(
                  color: Colors.grey.shade600,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ProfileStat {
  const _ProfileStat({
    required this.title,
    required this.value,
    required this.icon,
    required this.color,
  });

  final String title;
  final String value;
  final IconData icon;
  final Color color;
}

// lib/features/profile/presentation/widgets/profile_stats_dashboard.dart

import 'package:flutter/material.dart';

class ProfileStatsDashboard extends StatelessWidget {
  final int itemsListed;
  final int activeRentals;
  final double totalEarnings;
  final double totalSpent;

  const ProfileStatsDashboard({
    super.key,
    required this.itemsListed,
    required this.activeRentals,
    required this.totalEarnings,
    required this.totalSpent,
  });

  @override
  Widget build(BuildContext context) {
    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisSpacing: 14,
      mainAxisSpacing: 14,
      childAspectRatio: 1.6,
      children: [
        _buildStatCard("Items Listed", itemsListed.toString(), Colors.teal),
        _buildStatCard(
          "Active Rentals",
          activeRentals.toString(),
          Colors.blueAccent,
        ),
        _buildStatCard(
          "Earned",
          "EGP ${totalEarnings.toStringAsFixed(0)}",
          Colors.green,
        ),
        _buildStatCard(
          "Spent",
          "EGP ${totalSpent.toStringAsFixed(0)}",
          Colors.purple,
        ),
      ],
    );
  }

  Widget _buildStatCard(String title, String value, Color color) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: color.withOpacity(0.15), width: 1),
        boxShadow: [
          BoxShadow(
            color: color.withOpacity(0.04),
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            title,
            style: TextStyle(
              color: Colors.grey.shade600,
              fontSize: 13,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            value,
            style: TextStyle(
              color: color,
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:unitool_app/core/theme/app_color.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/app_button.dart';

class PrivacyScreen extends StatelessWidget {
  const PrivacyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text("Privacy Policy"), centerTitle: true),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(AppSpacing.s24),
              children: [
                Text(
                  "At UniTool, we take your privacy seriously. This Privacy Policy explains how we collect, use, and protect your data.",
                  style: AppTextStyles.bodyMedium,
                ),
                AppSpacing.verticalS24,

                _buildSection(
                  Icons.person_search_outlined,
                  "1. Information We Collect",
                  "• Personal: Name, email, student ID, university, major.\n• Transactions: Items rented, rental history, payment info.\n• Usage: Device info, IP, cookies.",
                ),

                _buildSection(
                  Icons.insights_outlined,
                  "2. How We Use Your Information",
                  "To verify your student status, manage accounts, process payments, and improve platform security.",
                ),

                _buildSection(
                  Icons.share_outlined,
                  "3. Information Sharing",
                  "We do NOT sell your data. We share only with other users (to facilitate rental) and legal authorities if required.",
                ),

                _buildSection(
                  Icons.verified_user_outlined,
                  "4. Data Security",
                  "We use SSL/TLS encryption, secure password hashing, and regular audits. Note: No internet transmission is 100% secure.",
                ),

                _buildSection(
                  Icons.contact_support_outlined,
                  "11. Contact Us",
                  "Questions? Contact privacy@unitool.com\nAddress: Cairo, Egypt",
                ),

                AppSpacing.verticalS24,
                Text(
                  "By using UniTool, you acknowledge that you have read and understood this Privacy Policy.",
                  style: AppTextStyles.bodyMedium.copyWith(
                    fontStyle: FontStyle.italic,
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(AppSpacing.s24),
            child: AppButton(
              text: "Understood",
              onPressed: () => Navigator.pop(context),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSection(IconData icon, String title, String content) {
    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.s24),
      padding: const EdgeInsets.all(AppSpacing.s16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: AppColors.primary, size: 22),
              AppSpacing.horizontalS12,
              Text(title, style: AppTextStyles.heading2.copyWith(fontSize: 16)),
            ],
          ),
          const Divider(height: 24),
          Text(content, style: AppTextStyles.bodyMedium.copyWith(height: 1.5)),
        ],
      ),
    );
  }
}

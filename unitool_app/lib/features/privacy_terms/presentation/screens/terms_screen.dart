import 'package:flutter/material.dart';
import 'package:unitool_app/core/theme/app_color.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/app_button.dart';

class TermsScreen extends StatelessWidget {
  const TermsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text("Terms of Service"),
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(AppSpacing.s24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    "Last updated: January 2025",
                    style: AppTextStyles.bodyMedium,
                  ),
                  AppSpacing.verticalS16,
                  _buildInfoCard(
                    "Please read carefully: By using UniTool, you agree to be bound by these Terms of Service. If you do not agree, please do not use our platform.",
                  ),
                  AppSpacing.verticalS24,

                  _sectionTitle("1. Acceptance of Terms"),
                  _bodyText(
                    "Welcome to UniTool (\"we,\" \"our,\" or \"us\"). By accessing or using our platform, you agree to comply with and be bound by these Terms of Service (\"Terms\"). UniTool is a peer-to-peer marketplace designed exclusively for university students to share, rent, and save money on academic tools and equipment.",
                  ),

                  _sectionTitle("2. Eligibility"),
                  _bulletPoint(
                    "Be currently enrolled in an accredited university",
                  ),
                  _bulletPoint("Be at least 18 years of age"),
                  _bulletPoint(
                    "Provide accurate and valid university email and student ID",
                  ),
                  _bulletPoint(
                    "Not have been previously banned from the platform",
                  ),

                  _sectionTitle("3. User Accounts"),
                  _bodyText(
                    "• Account Security: You are responsible for maintaining the confidentiality of your account credentials.\n• Accurate Information: You agree to provide truthful and complete information.\n• Account Suspension: We reserve the right to terminate accounts that violate these Terms.",
                  ),

                  _sectionTitle("4. Platform Usage"),
                  _bodyText(
                    "Permitted Use: Listing tools, renting from students, respectful communication.\nProhibited Activities: Illegal items, fraud, harassment, fake accounts.",
                  ),

                  _sectionTitle("5. Transactions"),
                  _bodyText(
                    "All rental transactions are agreements between individual users. UniTool acts as a facilitator and is not a party to these transactions.",
                  ),

                  _sectionTitle("11. Governing Law"),
                  _bodyText(
                    "These Terms are governed by the laws of Egypt. Any disputes shall be resolved in the courts of Cairo.",
                  ),

                  _sectionTitle("12. Contact Us"),
                  _bodyText(
                    "Email: legal@unitool.com\nSupport: support@unitool.com",
                  ),

                  AppSpacing.verticalS24,
                  Text(
                    "By clicking \"I Agree\" or using UniTool, you acknowledge that you have read, understood, and agree to be bound by these Terms.",
                    style: AppTextStyles.bodyMedium.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.s24),
              child: AppButton(
                text: "I Agree",
                onPressed: () => Navigator.pop(context),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // الميثودس المساعدة (Helper Methods)
  Widget _buildInfoCard(String text) => Container(
    padding: const EdgeInsets.all(AppSpacing.s16),
    decoration: BoxDecoration(
      color: Colors.orange.withOpacity(0.08),
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: Colors.orange.shade200),
    ),
    child: Text(
      text,
      style: const TextStyle(
        fontSize: 13,
        color: Colors.orange,
        fontWeight: FontWeight.w500,
      ),
    ),
  );

  Widget _sectionTitle(String title) => Padding(
    padding: const EdgeInsets.only(top: 24, bottom: 8),
    child: Text(
      title,
      style: AppTextStyles.heading2.copyWith(
        color: AppColors.primary,
        fontSize: 18,
      ),
    ),
  );

  Widget _bodyText(String text) =>
      Text(text, style: AppTextStyles.bodyMedium.copyWith(height: 1.5));

  Widget _bulletPoint(String text) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Icon(Icons.check_circle, size: 18, color: AppColors.primary),
        AppSpacing.horizontalS12,
        Expanded(child: Text(text, style: AppTextStyles.bodyMedium)),
      ],
    ),
  );
}

import 'package:flutter/material.dart';
import 'package:remixicon/remixicon.dart';
import 'package:unitool_app/core/theme/app_color.dart';
import 'package:unitool_app/core/theme/app_text_styles.dart';

Future<void> showVerificationDialog(
  BuildContext context, {

  required String title,

  required String message,

  String buttonText = "Got it",

  VoidCallback? onPressed,
}) {
  return showDialog(
    context: context,

    barrierDismissible: false,

    builder: (ctx) {
      return Dialog(
        backgroundColor: Colors.transparent,

        insetPadding: const EdgeInsets.symmetric(horizontal: 24),

        child: Container(
          padding: const EdgeInsets.all(24),

          decoration: BoxDecoration(
            color: AppColors.white,

            borderRadius: BorderRadius.circular(28),

            boxShadow: [
              BoxShadow(
                color: AppColors.accent.withOpacity(0.15),

                blurRadius: 25,

                offset: const Offset(0, 12),
              ),
            ],
          ),

          child: Column(
            mainAxisSize: MainAxisSize.min,

            children: [
              /// ICON
              Container(
                height: 90,
                width: 90,

                decoration: BoxDecoration(
                  shape: BoxShape.circle,

                  gradient: LinearGradient(
                    colors: [
                      AppColors.accent.withOpacity(0.25),

                      AppColors.primary.withOpacity(0.12),
                    ],
                  ),
                ),

                child: const Icon(
                  Remix.mail_line,

                  size: 50,

                  color: AppColors.accent,
                ),
              ),

              const SizedBox(height: 24),

              /// TITLE
              Text(
                title,

                textAlign: TextAlign.center,

                style: AppTextStyles.heading2.copyWith(
                  color: AppColors.secondary,

                  fontWeight: FontWeight.w800,
                ),
              ),

              const SizedBox(height: 12),

              /// MESSAGE
              Text(
                message,

                textAlign: TextAlign.center,

                style: AppTextStyles.bodyMedium.copyWith(
                  height: 1.7,

                  color: AppColors.grey,
                ),
              ),

              const SizedBox(height: 30),

              /// BUTTON
              SizedBox(
                width: double.infinity,

                height: 54,

                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.accent,

                    foregroundColor: AppColors.secondary,

                    elevation: 0,

                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(18),
                    ),
                  ),

                  onPressed: () {
                    Navigator.pop(ctx);

                    if (onPressed != null) {
                      onPressed();
                    }
                  },

                  child: Text(
                    buttonText,

                    style: AppTextStyles.buttonText.copyWith(
                      color: AppColors.secondary,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
}

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:unitool_app/core/theme/app_color.dart';
import 'package:unitool_app/core/theme/app_text_styles.dart';

enum AppButtonType {
  filled,
  outlined,
}

class AppButton extends StatelessWidget {
  final String text;
  final VoidCallback? onPressed;
  final bool isLoading;
  final IconData? icon;
  final AppButtonType type;
  final double height;
  final double borderRadius;

  const AppButton({
    super.key,
    required this.text,
    required this.onPressed,
    this.isLoading = false,
    this.icon,
    this.type = AppButtonType.filled,
    this.height = 55,
    this.borderRadius = 16,
  });

  bool get _isDisabled => onPressed == null || isLoading;

  @override
  Widget build(BuildContext context) {
    final bool isOutlined = type == AppButtonType.outlined;

    return SizedBox(
      width: double.infinity,
      height: height,

      child: ElevatedButton(
        onPressed: _isDisabled
            ? null
            : () {
                HapticFeedback.lightImpact();
                onPressed?.call();
              },

        style: ElevatedButton.styleFrom(
          elevation: 0,

          backgroundColor:
              isOutlined ? Colors.transparent : AppColors.primary,

          disabledBackgroundColor:
              isOutlined
                  ? Colors.transparent
                  : AppColors.primary.withOpacity(0.5),

          foregroundColor:
              isOutlined ? AppColors.primary : Colors.white,

          side:
              isOutlined
                  ? const BorderSide(
                      color: AppColors.primary,
                      width: 1.5,
                    )
                  : null,

          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(borderRadius),
          ),
        ),

        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 250),

          child: isLoading
              ? SizedBox(
                  key: const ValueKey('loading'),
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.5,
                    color:
                        isOutlined
                            ? AppColors.primary
                            : Colors.white,
                  ),
                )
              : Row(
                  key: const ValueKey('content'),
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (icon != null) ...[
                      Icon(icon, size: 20),
                      const SizedBox(width: 8),
                    ],

                    Text(
                      text,
                      style: AppTextStyles.buttonText.copyWith(
                        color:
                            isOutlined
                                ? AppColors.primary
                                : Colors.white,
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}
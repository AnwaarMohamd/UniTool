import 'package:flutter/material.dart';
import 'package:remixicon/remixicon.dart';
import 'package:unitool_app/core/helpers/app_regex.dart';
import 'package:unitool_app/core/theme/app_color.dart';
import 'package:unitool_app/core/theme/app_text_styles.dart';

enum FieldType {
  name,
  email,
  password,
  normal,
}

class AppTextField extends StatefulWidget {
  const AppTextField({
    super.key,
    required this.hint,
    required this.icon,
    this.controller,
    this.keyboardType,
    this.onChanged,
    this.suffixIcon,
    this.fieldType = FieldType.normal,
    this.isPassword = false,
  });

  final String hint;
  final IconData icon;
  final TextEditingController? controller;
  final TextInputType? keyboardType;
  final Function(String)? onChanged;
  final Widget? suffixIcon;
  final FieldType fieldType;
  final bool isPassword;

  @override
  State<AppTextField> createState() => _AppTextFieldState();
}

class _AppTextFieldState extends State<AppTextField> {
  bool obscure = true;

  final ValueNotifier<String> _textNotifier =
      ValueNotifier("");

  bool get _isValidEmail {
    return AppRegex.isEmailValid(
      _textNotifier.value.trim(),
    );
  }

  String? _validator(String? value) {
    switch (widget.fieldType) {
      case FieldType.name:
        if (value == null || value.trim().isEmpty) {
          return "Full name is required";
        }

        if (value.trim().length < 3) {
          return "Name must be at least 3 characters";
        }

        return null;

      case FieldType.email:
        if (value == null || value.trim().isEmpty) {
          return "Email is required";
        }

        if (!AppRegex.isEmailValid(value.trim())) {
          return "Enter a valid email";
        }

        return null;

      case FieldType.password:
        if (value == null || value.isEmpty) {
          return "Password is required";
        }

        if (!AppRegex.isPasswordValid(value)) {
          return "Password is too weak";
        }

        return null;

      case FieldType.normal:
        return null;
    }
  }

  Widget? _buildSuffixIcon() {
    /// PASSWORD ICON
    if (widget.isPassword) {
      return IconButton(
        onPressed: () {
          setState(() {
            obscure = !obscure;
          });
        },
        icon: Icon(
          obscure
              ? Remix.eye_off_line
              : Remix.eye_line,
          color: AppColors.grey,
        ),
      );
    }

    /// EMAIL VALIDATION ICON
    if (widget.fieldType == FieldType.email) {
      return ValueListenableBuilder(
        valueListenable: _textNotifier,

        builder: (_, value, __) {
          if (value.isEmpty) {
            return const SizedBox();
          }

          return Padding(
            padding: const EdgeInsets.only(right: 12),

            child: AnimatedSwitcher(
              duration: const Duration(
                milliseconds: 250,
              ),

              child: Icon(
                _isValidEmail
                    ? Remix.checkbox_circle_fill
                    : Remix.close_circle_fill,

                key: ValueKey(_isValidEmail),

                color: _isValidEmail
                    ? AppColors.success
                    : AppColors.error,
              ),
            ),
          );
        },
      );
    }

    return widget.suffixIcon;
  }

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: widget.controller,
      validator: _validator,
      keyboardType: widget.keyboardType,

      onChanged: (value) {
        _textNotifier.value = value;

        if (widget.onChanged != null) {
          widget.onChanged!(value);
        }
      },

      obscureText: widget.isPassword
          ? obscure
          : false,

      cursorColor: AppColors.primary,

      style: AppTextStyles.bodyLarge,

      decoration: InputDecoration(
        hintText: widget.hint,

        hintStyle:
            AppTextStyles.bodyMedium.copyWith(
          color: AppColors.hint,
        ),

        prefixIcon: Icon(
          widget.icon,
          color: AppColors.primary,
          size: 22,
        ),

        suffixIcon: _buildSuffixIcon(),

        filled: true,
        fillColor: AppColors.white,

        contentPadding:
            const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 18,
        ),

        errorStyle:
            AppTextStyles.bodyMedium.copyWith(
          color: AppColors.error,
          fontSize: 12,
        ),

        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: BorderSide.none,
        ),

        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: BorderSide(
            color: AppColors.border,
            width: 1.2,
          ),
        ),

        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: const BorderSide(
            color: AppColors.primary,
            width: 1.8,
          ),
        ),

        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: const BorderSide(
            color: AppColors.error,
            width: 1.5,
          ),
        ),

        focusedErrorBorder:
            OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: const BorderSide(
            color: AppColors.error,
            width: 1.8,
          ),
        ),
      ),
    );
  }
}
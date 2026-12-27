import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/theme/app_metrics.dart';

class CustomInput extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final String? hintText;
  final String? helperText;
  final bool obscureText;
  final String? Function(String?)? validator;
  final IconData? icon;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final Widget? suffixIcon;
  final List<TextInputFormatter>? inputFormatters;
  final bool enabled;
  final bool readOnly;
  final bool autofocus;
  final int maxLines;
  final VoidCallback? onTap;
  final Function(String)? onFieldSubmitted;

  const CustomInput({
    super.key,
    required this.controller,
    required this.label,
    this.hintText,
    this.helperText,
    this.obscureText = false,
    this.validator,
    this.icon,
    this.keyboardType,
    this.textInputAction,
    this.suffixIcon,
    this.inputFormatters,
    this.enabled = true,
    this.readOnly = false,
    this.autofocus = false,
    this.maxLines = 1,
    this.onTap,
    this.onFieldSubmitted,
  });

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme;
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppRadius.md),
      borderSide: BorderSide(color: color.outline.withValues(alpha: 0.5)),
    );

    return TextFormField(
      controller: controller,
      obscureText: obscureText,
      validator: validator,
      keyboardType: keyboardType,
      textInputAction: textInputAction,
      inputFormatters: inputFormatters,
      enabled: enabled,
      readOnly: readOnly,
      autofocus: autofocus,
      maxLines: maxLines,
      onTap: onTap,
      onFieldSubmitted: onFieldSubmitted,
      decoration: InputDecoration(
        labelText: label,
        hintText: hintText,
        helperText: helperText,
        helperMaxLines: 2,
        errorMaxLines: 2,
        prefixIcon: icon != null
            ? Icon(
                icon,
                size: 20,
                color: color.onSurface.withValues(alpha: 0.45),
              )
            : null,
        suffixIcon: suffixIcon,
        border: border,
        enabledBorder: border.copyWith(
          borderSide: BorderSide(color: color.outline.withValues(alpha: 0.4)),
        ),
        focusedBorder: border.copyWith(
          borderSide: BorderSide(color: color.primary, width: 1.5),
        ),
        errorBorder: border.copyWith(
          borderSide: BorderSide(color: color.error),
        ),
        focusedErrorBorder: border.copyWith(
          borderSide: BorderSide(color: color.error, width: 1.5),
        ),
        filled: true,
        fillColor: color.surfaceVariant.withValues(alpha: 0.25),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpace.lg,
          vertical: AppSpace.md + 2,
        ),
      ),
    );
  }
}

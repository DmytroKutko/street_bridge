import 'package:flutter/material.dart';
import 'package:street_bridge/core/theme/app_colors.dart';
import 'package:street_bridge/core/theme/app_spacing.dart';
import 'package:street_bridge/core/theme/app_typography.dart';

/// Midnight Club labelled text input with a stable `ValueKey` + `Semantics`
/// identifier and OS autofill hints (password managers save / fill
/// credentials; the app never stores passwords itself).
class PixelTextField extends StatelessWidget {
  const PixelTextField({
    required this.semanticsId,
    required this.label,
    required this.controller,
    this.autofillHints,
    this.keyboardType,
    this.textInputAction,
    this.obscureText = false,
    this.enabled = true,
    this.helperText,
    this.helperColor,
    this.errorText,
    this.maxLength,
    this.onChanged,
    this.onSubmitted,
    super.key,
  });

  final String semanticsId;
  final String label;
  final TextEditingController controller;
  final Iterable<String>? autofillHints;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final bool obscureText;
  final bool enabled;
  final String? helperText;
  final Color? helperColor;
  final String? errorText;
  final int? maxLength;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;

  @override
  Widget build(BuildContext context) {
    final message = errorText ?? helperText;
    final messageColor = errorText != null
        ? AppColors.statusError
        : (helperColor ?? AppColors.textSecondary);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          style: AppTypography.gameHud(
            fontSize: 14,
            color: AppColors.textLight,
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        Semantics(
          identifier: semanticsId,
          // Container only: the inner TextField provides the editable node.
          container: true,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: AppColors.bgRoomDeep,
              border: Border.all(
                color: errorText != null
                    ? AppColors.statusError
                    : AppColors.accentNeonCyan,
                width: 1.5,
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
              child: TextField(
                key: ValueKey<String>(semanticsId),
                controller: controller,
                enabled: enabled,
                autofillHints: enabled ? autofillHints : null,
                keyboardType: keyboardType,
                textInputAction: textInputAction,
                obscureText: obscureText,
                autocorrect: false,
                enableSuggestions: !obscureText,
                maxLength: maxLength,
                style: AppTypography.mono(fontSize: 15),
                cursorColor: AppColors.accentNeonCyan,
                decoration: InputDecoration(
                  hintText: label,
                  hintStyle: AppTypography.mono(
                    fontSize: 15,
                    color: AppColors.textMuted,
                  ),
                  counterText: '',
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  disabledBorder: InputBorder.none,
                  errorBorder: InputBorder.none,
                  focusedErrorBorder: InputBorder.none,
                  filled: false,
                  isDense: true,
                  contentPadding: const EdgeInsets.symmetric(vertical: 12),
                ),
                onChanged: onChanged,
                onSubmitted: onSubmitted,
              ),
            ),
          ),
        ),
        if (message != null) ...[
          const SizedBox(height: AppSpacing.xs),
          Text(
            message,
            style: AppTypography.body(fontSize: 13, color: messageColor),
          ),
        ],
      ],
    );
  }
}

import 'package:flutter/material.dart';

import '../constants/app_sizes.dart';
import '../constants/app_typography.dart';
import '../theme/app_color_palette.dart';

/// Form field rounded dengan prefix icon dan adaptasi tema Light/Dark.
/// Referensi: design-system.md § 3 – Form & Penataan Kartu
class CustomTextField extends StatelessWidget {
  const CustomTextField({
    super.key,
    required this.label,
    this.hint,
    this.prefixIcon,
    this.suffixText,
    this.helperText,
    this.keyboardType,
    this.controller,
    this.readOnly = false,
    this.onTap,
    this.semanticsId,
  });

  final String label;
  final String? hint;
  final IconData? prefixIcon;
  final String? suffixText;
  final String? helperText;
  final TextInputType? keyboardType;
  final TextEditingController? controller;
  final bool readOnly;
  final VoidCallback? onTap;
  final String? semanticsId;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: AppTypography.caption.copyWith(
            color: c.textSecondary,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: AppSizes.xs),
        Semantics(
          identifier: semanticsId,
          child: TextField(
            controller: controller,
            keyboardType: keyboardType,
            readOnly: readOnly,
            onTap: onTap,
            style: AppTypography.inputContent.copyWith(color: c.textPrimary),
            decoration: InputDecoration(
              hintText: hint,
              prefixIcon: prefixIcon != null
                  ? Icon(prefixIcon, size: AppSizes.iconMd, color: c.textHint)
                  : null,
              suffixText: suffixText,
              suffixStyle: AppTypography.caption.copyWith(
                color: c.textSecondary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
        if (helperText != null) ...[
          const SizedBox(height: AppSizes.xs),
          Text(
            helperText!,
            style: AppTypography.captionSmall.copyWith(
              color: c.textHint,
            ),
          ),
        ],
      ],
    );
  }
}

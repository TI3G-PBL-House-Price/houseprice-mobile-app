import 'package:flutter/material.dart';

import '../../../../core/constants/app_sizes.dart';
import '../../../../core/constants/app_typography.dart';
import '../../../../core/theme/app_color_palette.dart';

/// Form input khusus autentikasi dengan validasi visual, prefix icon,
/// dan suffix obscure toggle untuk kata sandi.
/// Referensi: docs/docs/design-system.md § 3C – Formulir Autentikasi
class AuthTextField extends StatefulWidget {
  const AuthTextField({
    super.key,
    required this.label,
    required this.hint,
    required this.prefixIcon,
    this.controller,
    this.isPassword = false,
    this.keyboardType,
    this.errorText,
    this.onChanged,
    this.semanticsId,
  });

  final String label;
  final String hint;
  final IconData prefixIcon;
  final TextEditingController? controller;
  final bool isPassword;
  final TextInputType? keyboardType;
  final String? errorText;
  final ValueChanged<String>? onChanged;
  final String? semanticsId;

  @override
  State<AuthTextField> createState() => _AuthTextFieldState();
}

class _AuthTextFieldState extends State<AuthTextField> {
  bool _obscureText = true;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final hasError = widget.errorText != null && widget.errorText!.isNotEmpty;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          widget.label,
          style: AppTypography.caption.copyWith(
            color: c.textSecondary,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: AppSizes.xs),
        Semantics(
          identifier: widget.semanticsId,
          child: TextField(
            controller: widget.controller,
            obscureText: widget.isPassword ? _obscureText : false,
            keyboardType: widget.keyboardType,
            style: AppTypography.inputContent.copyWith(color: c.textPrimary),
            onChanged: widget.onChanged,
            decoration: InputDecoration(
              hintText: widget.hint,
              filled: true,
              fillColor: c.surfaceMuted,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: AppSizes.base,
                vertical: AppSizes.md,
              ),
              prefixIcon: Icon(
                widget.prefixIcon,
                size: AppSizes.iconMd,
                color: hasError ? c.danger : c.textHint,
              ),
              suffixIcon: widget.isPassword
                  ? IconButton(
                      tooltip: _obscureText
                          ? 'Tampilkan kata sandi'
                          : 'Sembunyikan kata sandi',
                      icon: Icon(
                        _obscureText
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                        size: AppSizes.iconMd,
                        color: c.textHint,
                      ),
                      onPressed: () {
                        setState(() {
                          _obscureText = !_obscureText;
                        });
                      },
                    )
                  : null,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(AppSizes.radiusMd),
              borderSide: BorderSide(color: c.border),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(AppSizes.radiusMd),
              borderSide: hasError
                  ? BorderSide(color: c.danger, width: 1.2)
                  : BorderSide(color: c.border),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(AppSizes.radiusMd),
              borderSide: BorderSide(
                color: hasError ? c.danger : c.accent,
                width: 1.5,
              ),
            ),
            ),
          ),
        ),
        if (hasError) ...[
          const SizedBox(height: AppSizes.xs),
          Row(
            children: [
              Icon(
                Icons.error_outline_rounded,
                size: 14,
                color: c.danger,
              ),
              const SizedBox(width: AppSizes.xs),
              Expanded(
                child: Text(
                  widget.errorText!,
                  style: AppTypography.caption.copyWith(
                    color: c.danger,
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }
}

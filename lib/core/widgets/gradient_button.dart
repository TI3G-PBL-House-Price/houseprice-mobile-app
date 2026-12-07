import 'package:flutter/material.dart';

import '../constants/app_colors.dart';
import '../constants/app_sizes.dart';
import '../constants/app_typography.dart';
import '../theme/app_color_palette.dart';

/// Tombol gradasi Navy → Electric Blue (CTA).
/// Referensi: design-system.md § 1A – Gradient Button Primary
class GradientButton extends StatelessWidget {
  const GradientButton({
    super.key,
    required this.text,
    this.onPressed,
    this.icon,
    this.isExpanded = true,
    this.semanticsId,
  });

  final String text;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool isExpanded;
  final String? semanticsId;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final isDisabled = onPressed == null;

    final gradient = LinearGradient(
      colors: c.isDark
          ? const [Color(0xFF0A58CA), Color(0xFF2563EB)]
          : const [Color(0xFF001D4A), Color(0xFF0A58CA)],
      begin: Alignment.centerLeft,
      end: Alignment.centerRight,
    );

    return Opacity(
      opacity: isDisabled ? 0.55 : 1.0,
      child: SizedBox(
        width: isExpanded ? double.infinity : null,
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: gradient,
            borderRadius: BorderRadius.circular(AppSizes.radiusMd),
            boxShadow: c.isDark || isDisabled
                ? null
                : [
                    BoxShadow(
                      color: AppColors.primaryNavy.withValues(alpha: 0.18),
                      blurRadius: 10,
                      offset: const Offset(0, 3),
                    ),
                  ],
          ),
          child: Semantics(
            identifier: semanticsId,
            child: ElevatedButton(
              onPressed: onPressed,
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.transparent,
                disabledBackgroundColor: Colors.transparent,
                shadowColor: Colors.transparent,
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSizes.xl,
                  vertical: AppSizes.base,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppSizes.radiusMd),
                ),
              ),
              child: Row(
                mainAxisSize: isExpanded ? MainAxisSize.max : MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (icon != null) ...[
                    Icon(icon, size: AppSizes.iconMd, color: AppColors.white),
                    const SizedBox(width: AppSizes.sm),
                  ],
                  Flexible(
                    child: Text(
                      text,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.inputContent.copyWith(
                        color: AppColors.white,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

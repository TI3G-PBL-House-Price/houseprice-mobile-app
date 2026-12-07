import 'package:flutter/material.dart';

import '../constants/app_sizes.dart';
import '../constants/app_typography.dart';
import '../theme/app_color_palette.dart';

/// Tipe status evaluasi harga / KPR.
enum StatusType { murah, wajar, mahal }

/// Lencana pil status (Murah / Wajar / Mahal) yang adaptif untuk Light & Dark Mode.
/// Referensi: design-system.md § 1B – Indikator Status & Semantik
class StatusBadge extends StatelessWidget {
  const StatusBadge({
    super.key,
    required this.type,
    required this.label,
  });

  final StatusType type;
  final String label;

  Color _backgroundColor(AppColorPalette c) {
    switch (type) {
      case StatusType.murah:
        return c.successBg;
      case StatusType.wajar:
        return c.accentBg;
      case StatusType.mahal:
        return c.dangerBg;
    }
  }

  Color _textColor(AppColorPalette c) {
    switch (type) {
      case StatusType.murah:
        return c.success;
      case StatusType.wajar:
        return c.accent;
      case StatusType.mahal:
        return c.danger;
    }
  }

  IconData get _icon {
    switch (type) {
      case StatusType.murah:
        return Icons.trending_down_rounded;
      case StatusType.wajar:
        return Icons.check_circle_outline_rounded;
      case StatusType.mahal:
        return Icons.trending_up_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final fg = _textColor(c);

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSizes.md,
        vertical: AppSizes.xs + 2,
      ),
      decoration: BoxDecoration(
        color: _backgroundColor(c),
        borderRadius: BorderRadius.circular(AppSizes.radiusLg),
        border: Border.all(color: fg.withValues(alpha: 0.25)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(_icon, size: AppSizes.iconSm, color: fg),
          const SizedBox(width: AppSizes.xs),
          Text(
            label,
            style: AppTypography.caption.copyWith(
              color: fg,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

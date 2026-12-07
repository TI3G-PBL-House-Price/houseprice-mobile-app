import 'package:flutter/material.dart';

import '../../../../core/constants/app_sizes.dart';
import '../../../../core/constants/app_typography.dart';
import '../../../../core/theme/app_color_palette.dart';
import '../../../../core/widgets/house_price_logo.dart';

/// Header visual modul autentikasi dengan logo resmi dan headline teks.
class AuthHeader extends StatelessWidget {
  const AuthHeader({
    super.key,
    required this.title,
    required this.subtitle,
  });

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const HousePriceLogo(size: 56),
        const SizedBox(height: AppSizes.lg),
        Text(
          title,
          style: AppTypography.headlineBold.copyWith(color: c.textPrimary),
        ),
        const SizedBox(height: AppSizes.xs),
        Text(
          subtitle,
          style: AppTypography.bodyRegular.copyWith(color: c.textSecondary),
        ),
      ],
    );
  }
}

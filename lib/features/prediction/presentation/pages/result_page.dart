import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../core/constants/app_sizes.dart';
import '../../../../core/constants/app_typography.dart';
import '../../../../core/theme/app_color_palette.dart';
import '../../../../core/widgets/gradient_button.dart';
import '../../../../core/widgets/house_price_app_bar.dart';
import '../../data/prediction_result_data.dart';

/// Layar Hasil Estimasi Valuasi Properti (FR-MOB-03).
class ResultPage extends StatelessWidget {
  const ResultPage({
    super.key,
    this.data = PredictionResultData.sample,
    this.autoSaved = false,
  });

  final PredictionResultData data;

  /// Dipertahankan agar pemanggil lama tetap kompatibel. Hasil prediksi sudah
  /// otomatis tersimpan ke riwayat oleh halaman pemanggil.
  final bool autoSaved;

  static final _currencyFormat = NumberFormat('#,###', 'id_ID');

  String _short(int v) {
    if (v >= 1000000000) {
      return 'Rp ${(v / 1000000000).toStringAsFixed(2).replaceAll('.', ',')} M';
    }
    if (v >= 1000000) {
      return 'Rp ${(v / 1000000).toStringAsFixed(1).replaceAll('.', ',')} Jt';
    }
    return _full(v);
  }

  String _full(int v) => 'Rp ${_currencyFormat.format(v)}';

  String _perM2(int v) =>
      'Rp ${(v / 1000000).toStringAsFixed(1).replaceAll('.', ',')} Jt / m\u00B2';

  BoxDecoration _cardDecoration(AppColorPalette c) {
    return BoxDecoration(
      color: c.surface,
      borderRadius: BorderRadius.circular(AppSizes.radiusLg),
      border: Border.all(color: c.border),
      boxShadow: c.isDark
          ? null
          : [
              BoxShadow(
                color: const Color(0xFF0B192E).withValues(alpha: 0.04),
                blurRadius: 10,
                offset: const Offset(0, 2),
              ),
            ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Scaffold(
      backgroundColor: c.canvas,
      appBar: const HousePriceAppBar(
        title: 'Hasil Valuasi Properti',
        showBackButton: true,
      ),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(AppSizes.base),
              child: Column(
                children: [
                  _buildEstimationCard(c, data),
                  const SizedBox(height: AppSizes.base),
                  _buildDataCard(context, c, data),
                  const SizedBox(height: AppSizes.base),
                ],
              ),
            ),
          ),
          _buildActions(context, c),
        ],
      ),
    );
  }

  /// CARD 1: Estimasi Nilai Pasar
  Widget _buildEstimationCard(AppColorPalette c, PredictionResultData d) {
    return Container(
      width: double.infinity,
      decoration: _cardDecoration(c),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.all(AppSizes.base),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.bar_chart_rounded,
                      size: 18,
                      color: c.accent,
                    ),
                    const SizedBox(width: AppSizes.xs),
                    Text(
                      'ESTIMASI NILAI PASAR',
                      style: AppTypography.caption.copyWith(
                        fontWeight: FontWeight.w700,
                        color: c.textPrimary,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ],
                ),
                Divider(height: AppSizes.lg, color: c.border),
                Text(
                  'Rentang Harga Pasar Wajar',
                  style: AppTypography.bodySmall.copyWith(
                    color: c.textSecondary,
                  ),
                ),
                const SizedBox(height: AppSizes.sm),
                Wrap(
                  crossAxisAlignment: WrapCrossAlignment.end,
                  spacing: AppSizes.sm,
                  children: [
                    Text(
                      _short(d.lowerBound),
                      style: AppTypography.headlineBold.copyWith(
                        color: c.textPrimary,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: Text(
                        'sampai',
                        style: AppTypography.bodySmall.copyWith(
                          color: c.textSecondary,
                        ),
                      ),
                    ),
                    Text(
                      _short(d.upperBound),
                      style: AppTypography.headlineBold.copyWith(
                        color: c.accent,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSizes.xs),
                Text(
                  '(${_full(d.lowerBound)} - ${_full(d.upperBound)})',
                  style: AppTypography.captionSmall.copyWith(
                    color: c.textHint,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                if (d.predictedPrice != null && d.predictedPrice! > 0) ...[
                  const SizedBox(height: AppSizes.xs),
                  Text(
                    'Estimasi Nilai Tengah: ${_full(d.midPrice)}',
                    style: AppTypography.caption.copyWith(
                      color: c.textSecondary,
                      fontWeight: FontWeight.w600,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
                if (d.algorithm != null || d.modelVersion != null) ...[
                  const SizedBox(height: AppSizes.sm),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSizes.sm,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: c.accentBg,
                      borderRadius: BorderRadius.circular(AppSizes.radiusSm),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.memory_rounded,
                          size: 14,
                          color: c.accent,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          '${d.algorithm ?? 'XGBoost'} '
                          '(${d.modelVersion ?? 'v2.0.0'})'
                          '${d.latencyMs != null ? ' • ${d.latencyMs}ms' : ''}',
                          style: AppTypography.captionSmall.copyWith(
                            color: c.accent,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(
              horizontal: AppSizes.base,
              vertical: AppSizes.md,
            ),
            decoration: BoxDecoration(
              color: c.surfaceMuted,
              borderRadius: const BorderRadius.vertical(
                bottom: Radius.circular(AppSizes.radiusLg),
              ),
              border: Border(top: BorderSide(color: c.border)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Harga Rata-Rata Bangunan',
                  style: AppTypography.bodySmall.copyWith(
                    color: c.textSecondary,
                  ),
                ),
                Text(
                  _perM2(d.avgPerM2),
                  style: AppTypography.caption.copyWith(
                    fontWeight: FontWeight.w700,
                    color: c.textPrimary,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// CARD 2: Berdasarkan Data Properti
  Widget _buildDataCard(
    BuildContext context,
    AppColorPalette c,
    PredictionResultData d,
  ) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSizes.base),
      decoration: _cardDecoration(c),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.fact_check_rounded,
                size: 22,
                color: c.accent,
              ),
              const SizedBox(width: AppSizes.sm),
              Expanded(
                child: Text(
                  'Berdasarkan Data Properti',
                  style: AppTypography.sectionHeader.copyWith(
                    color: c.textPrimary,
                  ),
                ),
              ),
              GestureDetector(
                onTap: () => Navigator.pop(context),
                child: Text(
                  'Ubah',
                  style: AppTypography.caption.copyWith(
                    color: c.accent,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSizes.md),
          _InfoTile(
            icon: Icons.location_city_rounded,
            label: 'Kota',
            value: d.city,
          ),
          const SizedBox(height: AppSizes.sm),
          _InfoTile(
            icon: Icons.location_on_rounded,
            label: 'Kecamatan',
            value: d.district,
          ),
          const SizedBox(height: AppSizes.sm),
          Row(
            children: [
              Expanded(
                child: _InfoTile(
                  icon: Icons.crop_landscape_rounded,
                  label: 'Luas Tanah',
                  value: '${d.landArea} m\u00B2',
                ),
              ),
              const SizedBox(width: AppSizes.sm),
              Expanded(
                child: _InfoTile(
                  icon: Icons.home_rounded,
                  label: 'Luas Bangunan',
                  value: '${d.buildingArea} m\u00B2',
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSizes.sm),
          Row(
            children: [
              Expanded(
                child: _InfoTile(
                  icon: Icons.bed_rounded,
                  label: 'Kamar Tidur',
                  value: '${d.bedrooms} Kamar',
                ),
              ),
              const SizedBox(width: AppSizes.sm),
              Expanded(
                child: _InfoTile(
                  icon: Icons.shower_rounded,
                  label: 'Kamar Mandi',
                  value: '${d.bathrooms} Kamar',
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSizes.sm),
          _InfoTile(
            icon: Icons.directions_car_rounded,
            label: 'Kapasitas Garasi',
            value: '${d.garage} Mobil / Carport',
          ),
        ],
      ),
    );
  }

  /// Tombol aksi bawah: satu tombol "Hitung Ulang" (kembali ke form).
  Widget _buildActions(BuildContext context, AppColorPalette c) {
    return Container(
      decoration: BoxDecoration(
        color: c.surface,
        border: Border(top: BorderSide(color: c.border)),
      ),
      padding: const EdgeInsets.fromLTRB(
        AppSizes.base,
        AppSizes.md,
        AppSizes.base,
        AppSizes.md,
      ),
      child: SafeArea(
        top: false,
        child: GradientButton(
          text: 'Hitung Ulang',
          icon: Icons.refresh_rounded,
          onPressed: () => Navigator.pop(context),
        ),
      ),
    );
  }
}

class _InfoTile extends StatelessWidget {
  const _InfoTile({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSizes.sm),
      decoration: BoxDecoration(
        color: c.surfaceMuted,
        borderRadius: BorderRadius.circular(AppSizes.radiusMd),
        border: Border.all(color: c.border),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(AppSizes.sm),
            decoration: BoxDecoration(
              color: c.surface,
              borderRadius: BorderRadius.circular(AppSizes.radiusSm),
              border: Border.all(color: c.border),
            ),
            child: Icon(
              icon,
              size: 18,
              color: c.accent,
            ),
          ),
          const SizedBox(width: AppSizes.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: AppTypography.captionSmall.copyWith(color: c.textHint),
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: AppTypography.caption.copyWith(
                    fontWeight: FontWeight.w600,
                    color: c.textPrimary,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Alias ResultScreen agar kompatibel dengan penamaan lama.
typedef ResultScreen = ResultPage;

import 'package:flutter/material.dart';

import '../../../../core/constants/app_sizes.dart';
import '../../../../core/constants/app_typography.dart';
import '../../../../core/theme/app_color_palette.dart';
import '../../../../core/widgets/gradient_button.dart';
import '../../../../core/widgets/house_price_app_bar.dart';
import '../../../../core/widgets/status_badge.dart';
import '../../business_logic/kpr_calculator.dart';
import '../../utils/currency_formatter.dart';

/// Layar Hasil Simulasi KPR (FR-MOB-05 Result).
/// Referensi: design-system.md § 4B – Layar Hasil KPR
/// Tanggung jawab: Naufal Abid Aurizky
class KprResultPage extends StatelessWidget {
  const KprResultPage({
    super.key,
    this.result = KprResult.sample,
    this.hargaProperti = 2500000000,
    this.sukuBunga = 6.5,
    this.tenor = 20,
    this.pendapatanBersih = 25000000,
    this.showTahunan = false,
  });

  final KprResult result;
  final double hargaProperti;
  final double sukuBunga;
  final int tenor;
  final double pendapatanBersih;
  final bool showTahunan;

  String _fmt(double v) => CurrencyFormatter.formatRupiah(v);
  String _fmtCompact(double v) => CurrencyFormatter.formatCompact(v);

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Scaffold(
      backgroundColor: c.canvas,
      appBar: const HousePriceAppBar(
        title: 'Hasil Simulasi KPR',
        showBackButton: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSizes.base),
        child: Column(
          children: [
            _buildAngsuranCard(c),
            const SizedBox(height: AppSizes.base),
            _buildDsrCard(c),
            const SizedBox(height: AppSizes.base),
            _buildCompositionCard(c),
            const SizedBox(height: AppSizes.base),
            _buildRingkasanCard(context, c),
            const SizedBox(height: AppSizes.base),
            _buildDisclaimer(c),
            const SizedBox(height: AppSizes.lg),
            GradientButton(
              text: 'Hitung Ulang',
              icon: Icons.refresh_rounded,
              onPressed: () => Navigator.pop(context),
            ),
            const SizedBox(height: AppSizes.xxl),
          ],
        ),
      ),
    );
  }

  Widget _buildAngsuranCard(AppColorPalette c) {
    final angsuran =
        showTahunan ? result.angsuranTahunan : result.angsuranBulanan;
    final labelPeriode = showTahunan ? 'Angsuran Tahunan' : 'Angsuran Bulanan';
    final subLabel = showTahunan
        ? '${_fmtCompact(result.angsuranBulanan)} per bulan'
        : '${_fmtCompact(result.angsuranTahunan)} per tahun';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSizes.xl),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [c.heroStart, c.heroEnd],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(AppSizes.radiusLg),
        border: Border.all(color: Colors.white.withValues(alpha: 0.10)),
        boxShadow: c.isDark
            ? null
            : [
                BoxShadow(
                  color: const Color(0xFF0B192E).withValues(alpha: 0.22),
                  blurRadius: 16,
                  offset: const Offset(0, 6),
                ),
              ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            labelPeriode,
            style: AppTypography.caption.copyWith(
              color: Colors.white.withValues(alpha: 0.75),
            ),
          ),
          const SizedBox(height: AppSizes.sm),
          Text(
            _fmt(angsuran),
            style: AppTypography.displayNominal.copyWith(color: Colors.white),
          ),
          const SizedBox(height: 2),
          Text(
            subLabel,
            style: AppTypography.captionSmall.copyWith(
              color: Colors.white.withValues(alpha: 0.70),
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(height: AppSizes.base),
          Wrap(
            spacing: AppSizes.sm,
            runSpacing: AppSizes.xs,
            children: [
              _chip('DP ${result.dpPercentage.toStringAsFixed(0)}%',
                  Icons.account_balance_wallet_rounded),
              _chip('$sukuBunga% p.a.', Icons.percent_rounded),
              _chip('$tenor Tahun', Icons.calendar_today_rounded),
            ],
          ),
        ],
      ),
    );
  }

  Widget _chip(String label, IconData icon) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withValues(alpha: 0.22)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: Colors.white, size: 11),
          const SizedBox(width: 4),
          Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  BoxDecoration _surfaceCard(AppColorPalette c) {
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

  Widget _buildDsrCard(AppColorPalette c) {
    final isIdeal = result.isDsrAman;
    final Color statusColor = result.dsrPercentage <= 30
        ? c.success
        : result.dsrPercentage <= 40
            ? c.accent
            : c.danger;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSizes.base),
      decoration: _surfaceCard(c),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(AppSizes.sm),
                decoration: BoxDecoration(
                  color: isIdeal ? c.successBg : c.dangerBg,
                  borderRadius: BorderRadius.circular(AppSizes.radiusSm),
                ),
                child: Icon(
                  Icons.shield_rounded,
                  size: AppSizes.iconMd,
                  color: isIdeal ? c.success : c.danger,
                ),
              ),
              const SizedBox(width: AppSizes.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Evaluasi Kapasitas Bayar (DSR)',
                      style: AppTypography.sectionHeader.copyWith(
                        color: c.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Debt Service Ratio: ${result.dsrPercentage.toStringAsFixed(1)}%',
                      style: AppTypography.bodySmall.copyWith(
                        color: c.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSizes.xs),
              StatusBadge(
                type: result.dsrPercentage <= 30
                    ? StatusType.murah
                    : result.dsrPercentage <= 40
                        ? StatusType.wajar
                        : StatusType.mahal,
                label: result.dsrLabel,
              ),
            ],
          ),
          const SizedBox(height: AppSizes.base),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: (result.dsrPercentage / 100).clamp(0.0, 1.0),
              backgroundColor: c.surfaceMuted,
              color: statusColor,
              minHeight: 8,
            ),
          ),
          const SizedBox(height: AppSizes.sm),
          Text(
            isIdeal
                ? 'Cicilan ${result.dsrPercentage.toStringAsFixed(1)}% dari pendapatan — masih dalam batas OJK (≤40%)'
                : 'Cicilan melebihi batas rekomendasi OJK 40%. Pertimbangkan menambah DP atau memperpanjang tenor.',
            style: AppTypography.captionSmall.copyWith(
              color: c.textSecondary,
            ),
          ),
          const SizedBox(height: AppSizes.md),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _dsrInfo(c, 'Pendapatan Bersih', _fmtCompact(pendapatanBersih)),
              _dsrInfo(
                c,
                'Angsuran/Bulan',
                _fmtCompact(result.angsuranBulanan),
              ),
              _dsrInfo(c, 'Pinjaman Pokok', _fmtCompact(result.pokokPinjaman)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _dsrInfo(AppColorPalette c, String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: AppTypography.captionSmall.copyWith(color: c.textSecondary),
        ),
        Text(
          value,
          style: AppTypography.caption.copyWith(
            fontWeight: FontWeight.w700,
            color: c.textPrimary,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }

  Widget _buildCompositionCard(AppColorPalette c) {
    final pPct = result.totalPembayaran > 0
        ? (result.pokokPinjaman / result.totalPembayaran * 100).round()
        : 50;
    final bPct = 100 - pPct;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSizes.base),
      decoration: _surfaceCard(c),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Komposisi Angsuran',
                style: AppTypography.sectionHeader.copyWith(
                  color: c.textPrimary,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: c.surfaceMuted,
                  borderRadius: BorderRadius.circular(AppSizes.radiusSm),
                  border: Border.all(color: c.border),
                ),
                child: Text(
                  '${tenor * 12} Bulan',
                  style: AppTypography.captionSmall.copyWith(
                    color: c.textSecondary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSizes.base),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: SizedBox(
              height: 20,
              child: Row(
                children: [
                  Expanded(
                    flex: (pPct * 10).clamp(1, 999),
                    child: Container(color: c.accent),
                  ),
                  Expanded(
                    flex: (bPct * 10).clamp(1, 999),
                    child: Container(color: c.accent.withValues(alpha: 0.35)),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSizes.sm),
          Row(
            children: [
              _buildLegendDot(c, c.accent, 'Pokok ($pPct%)'),
              const SizedBox(width: AppSizes.base),
              _buildLegendDot(
                c,
                c.accent.withValues(alpha: 0.35),
                'Bunga ($bPct%)',
              ),
            ],
          ),
          const SizedBox(height: AppSizes.lg),
          _buildBreakdownRow(c, 'Total Pinjaman Pokok', result.pokokPinjaman),
          _buildBreakdownRow(c, 'Total Estimasi Bunga', result.totalBunga),
          Divider(height: AppSizes.lg, color: c.border),
          _buildBreakdownRow(
            c,
            'Total Beban KPR',
            result.totalPembayaran,
            isBold: true,
          ),
        ],
      ),
    );
  }

  Widget _buildLegendDot(AppColorPalette c, Color color, String label) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: AppSizes.xs),
        Text(
          label,
          style: AppTypography.captionSmall.copyWith(color: c.textSecondary),
        ),
      ],
    );
  }

  Widget _buildBreakdownRow(
    AppColorPalette c,
    String label,
    double value, {
    bool isBold = false,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSizes.sm),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: isBold
                ? AppTypography.inputContent.copyWith(color: c.textPrimary)
                : AppTypography.bodyRegular.copyWith(color: c.textSecondary),
          ),
          Text(
            _fmt(value),
            style: isBold
                ? AppTypography.inputContent.copyWith(
                    color: c.accent,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  )
                : AppTypography.inputContent.copyWith(
                    color: c.textPrimary,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildRingkasanCard(BuildContext context, AppColorPalette c) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSizes.base),
      decoration: _surfaceCard(c),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Ringkasan Data Input',
                style: AppTypography.sectionHeader.copyWith(
                  color: c.textPrimary,
                ),
              ),
              TextButton.icon(
                onPressed: () => Navigator.pop(context),
                icon: Icon(Icons.edit_outlined, size: 14, color: c.accent),
                label: Text(
                  'Ubah',
                  style: AppTypography.caption.copyWith(
                    color: c.accent,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSizes.sm),
          _detailRow(c, 'Harga Properti', _fmt(hargaProperti)),
          _detailRow(
            c,
            'Uang Muka (DP ${result.dpPercentage.toStringAsFixed(0)}%)',
            _fmt(result.uangMuka),
          ),
          _detailRow(c, 'Plafon Pokok Pinjaman', _fmt(result.pokokPinjaman)),
          _detailRow(c, 'Suku Bunga KPR', '$sukuBunga% Fixed p.a.'),
          _detailRow(
            c,
            'Jangka Waktu',
            '$tenor Tahun (${tenor * 12} Bulan)',
          ),
          _detailRow(c, 'Pendapatan Bersih', '${_fmt(pendapatanBersih)} /bln'),
          _detailRow(c, 'Metode Perhitungan', 'Bunga Anuitas Tetap'),
        ],
      ),
    );
  }

  Widget _detailRow(AppColorPalette c, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 4,
            child: Text(
              label,
              style: AppTypography.captionSmall.copyWith(
                color: c.textSecondary,
                height: 1.4,
              ),
            ),
          ),
          Expanded(
            flex: 5,
            child: Text(
              value,
              style: AppTypography.caption.copyWith(
                fontWeight: FontWeight.w600,
                color: c.textPrimary,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
              textAlign: TextAlign.right,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDisclaimer(AppColorPalette c) {
    return Container(
      padding: const EdgeInsets.all(AppSizes.md),
      decoration: BoxDecoration(
        color: c.surfaceMuted,
        borderRadius: BorderRadius.circular(AppSizes.radiusMd),
        border: Border.all(color: c.border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.info_outline_rounded, color: c.textSecondary, size: 16),
          const SizedBox(width: AppSizes.sm),
          Expanded(
            child: Text(
              'Simulasi ini merupakan estimasi indikatif berdasarkan metode bunga anuitas. Suku bunga dan ketentuan persetujuan akhir mengikuti kebijakan penilaian risiko masing-masing bank yang diawasi oleh Otoritas Jasa Keuangan (OJK).',
              style: AppTypography.captionSmall.copyWith(
                color: c.textSecondary,
                height: 1.5,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Alias KprResultScreen agar kompatibel dengan penamaan lama.
typedef KprResultScreen = KprResultPage;

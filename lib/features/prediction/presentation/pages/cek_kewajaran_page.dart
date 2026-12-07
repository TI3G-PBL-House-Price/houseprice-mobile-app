import 'package:flutter/material.dart';

import '../../../../core/constants/app_sizes.dart';
import '../../../../core/constants/app_typography.dart';
import '../../../../core/failures.dart';
import '../../../../core/session/auth_session.dart';
import '../../../../core/theme/app_color_palette.dart';
import '../../../../core/widgets/gradient_button.dart';
import '../../../../core/widgets/house_price_app_bar.dart';
import '../../../../core/widgets/section_card.dart';
import '../../../../core/widgets/status_badge.dart';
import '../../../../routes.dart';
import '../../../history/presentation/widgets/history_bottom_sheet.dart';
import '../../../kpr/business_logic/kpr_calculator.dart';
import '../../../kpr/utils/currency_formatter.dart';
import '../../data/prediction_result_data.dart';
import '../../data/prediction_service.dart';
import '../widgets/property_specification_form.dart';

/// Bagian "Cek Kewajaran Harga": input harga penawaran, tombol evaluasi, dan
/// hasil Murah / Wajar / Mahal.
class CekKewajaranSection extends StatefulWidget {
  const CekKewajaranSection({super.key, required this.controller});

  final PropertySpecController controller;

  @override
  State<CekKewajaranSection> createState() => _CekKewajaranSectionState();
}

class _CekKewajaranSectionState extends State<CekKewajaranSection> {
  final _offerCtrl = TextEditingController();
  KewajaranResult? _result;
  bool _isEvaluating = false;

  @override
  void dispose() {
    _offerCtrl.dispose();
    super.dispose();
  }

  String _short(int v) {
    if (v >= 1000000000) {
      return 'Rp ${(v / 1000000000).toStringAsFixed(2).replaceAll('.', ',')} M';
    }
    if (v >= 1000000) {
      return 'Rp ${(v / 1000000).toStringAsFixed(1).replaceAll('.', ',')} Jt';
    }
    return CurrencyFormatter.formatRupiah(v.toDouble());
  }

  void _showMessage(String message) {
    if (!mounted) return;
    final c = context.colors;
    ScaffoldMessenger.of(context)
      ..removeCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: c.danger,
          duration: const Duration(seconds: 2),
        ),
      );
  }

  Future<void> _evaluate() async {
    final offer = int.tryParse(_offerCtrl.text.replaceAll(RegExp(r'[^\d]'), ''));
    if (offer == null || offer <= 0) {
      _showMessage('Masukkan harga penawaran penjual yang valid');
      return;
    }

    final check = widget.controller.validate();
    if (check.error != null) {
      _showMessage(check.error!);
      return;
    }
    final input = check.input!;

    setState(() {
      _isEvaluating = true;
      _result = null;
    });

    if (AuthSession.isTestMode) {
      _applyResult(buildTestPrediction(input), offer);
      return;
    }

    PredictionResultData data;
    try {
      data = await PredictionService.predictPrice(
        city: input.city,
        district: input.district,
        surfaceArea: input.landArea,
        buildingArea: input.buildingArea,
        bed: input.bed,
        bath: input.bath,
        carport: input.carport,
      );
    } on AuthFailure {
      await AuthSession.clearLocalSession();
      if (!mounted) return;
      final c = context.colors;
      setState(() => _isEvaluating = false);
      ScaffoldMessenger.of(context)
        ..removeCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: const Text('Sesi telah berakhir. Silakan masuk kembali.'),
            backgroundColor: c.danger,
            duration: const Duration(seconds: 3),
          ),
        );
      Navigator.pushNamed(context, AppRoutes.login);
      return;
    } on ValidationFailure catch (e) {
      if (!mounted) return;
      setState(() => _isEvaluating = false);
      _showMessage(e.message);
      return;
    } catch (e) {
      if (!mounted) return;
      setState(() => _isEvaluating = false);
      showPredictionConnectionErrorDialog(
        context: context,
        errorMessage: e.toString(),
        onUseOffline: () {
          if (!mounted) return;
          setState(() => _isEvaluating = true);
          _applyResult(buildOfflinePrediction(input), offer);
        },
      );
      return;
    }

    if (!mounted) return;
    _applyResult(data, offer);
  }

  void _applyResult(PredictionResultData data, int offer) {
    final result = KewajaranCalculator.evaluasi(
      hargaPenawaran: offer.toDouble(),
      estimasiMin: data.lowerBound.toDouble(),
      estimasiMax: data.upperBound.toDouble(),
      hargaEstimasi: data.predictedPrice,
    );

    HistoryBottomSheet.addRecord(
      type: 'prediksi',
      location: '${data.city} - ${data.district}',
      result: data.midPrice,
      remoteId: data.predictionId,
      bed: data.bedrooms,
      bath: data.bathrooms,
      carport: data.garage,
      surfaceArea: data.landArea.toDouble(),
      buildingArea: data.buildingArea.toDouble(),
      modelVersion: data.modelVersion,
    );

    if (!mounted) return;
    setState(() {
      _result = result;
      _isEvaluating = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return SectionCard(
      icon: Icons.price_check_rounded,
      title: 'Cek Kewajaran Harga',
      badge: 'Perbandingan ML',
      children: [
        Text(
          'Masukkan harga yang ditawarkan penjual. Sistem akan membandingkannya dengan estimasi harga pasar berdasarkan spesifikasi properti di atas.',
          style: AppTypography.bodySmall.copyWith(color: c.textSecondary),
        ),
        const SizedBox(height: AppSizes.md),
        Text(
          'Harga Penawaran Penjual (Rp)',
          style: AppTypography.caption.copyWith(
            color: c.textSecondary,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: AppSizes.xs),
        Semantics(
          identifier: 'fairness_offer_price_input',
          child: TextField(
            controller: _offerCtrl,
            style: AppTypography.inputContent.copyWith(color: c.textPrimary),
            keyboardType: TextInputType.number,
            inputFormatters: [ThousandsSeparatorInputFormatter()],
            decoration: InputDecoration(
              hintText: 'Contoh: 2.500.000.000',
              prefixIcon: Icon(Icons.payments_rounded, color: c.textHint),
              prefixText: 'Rp  ',
              prefixStyle: AppTypography.inputContent.copyWith(color: c.accent),
            ),
          ),
        ),
        const SizedBox(height: AppSizes.md),
        GradientButton(
          semanticsId: 'fairness_submit_button',
          text: _isEvaluating ? 'Mengevaluasi...' : 'Evaluasi Kewajaran',
          icon: _isEvaluating ? null : Icons.assessment_rounded,
          onPressed: _isEvaluating ? null : _evaluate,
        ),
        if (_result != null) ...[
          const SizedBox(height: AppSizes.base),
          Divider(color: c.border),
          const SizedBox(height: AppSizes.sm),
          _buildResult(c, _result!),
        ],
      ],
    );
  }

  Widget _buildResult(AppColorPalette c, KewajaranResult kr) {
    final StatusType badgeType;
    final Color statusColor;
    final Color statusBg;
    final IconData statusIcon;

    switch (kr.status) {
      case StatusKewajaran.murah:
        badgeType = StatusType.murah;
        statusColor = c.success;
        statusBg = c.successBg;
        statusIcon = Icons.trending_down_rounded;
      case StatusKewajaran.wajar:
        badgeType = StatusType.wajar;
        statusColor = c.accent;
        statusBg = c.accentBg;
        statusIcon = Icons.check_circle_outline_rounded;
      case StatusKewajaran.mahal:
        badgeType = StatusType.mahal;
        statusColor = c.danger;
        statusBg = c.dangerBg;
        statusIcon = Icons.trending_up_rounded;
    }

    final deviasiText = kr.deviasi.abs() < 0.05
        ? '0.0'
        : '${kr.deviasi >= 0 ? '+' : ''}${kr.deviasi.toStringAsFixed(1)}';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Center(
          child: Column(
            children: [
              Container(
                padding: const EdgeInsets.all(AppSizes.md),
                decoration: BoxDecoration(
                  color: statusBg,
                  shape: BoxShape.circle,
                ),
                child: Icon(statusIcon, color: statusColor, size: 32),
              ),
              const SizedBox(height: AppSizes.sm),
              StatusBadge(type: badgeType, label: kr.labelStatus),
            ],
          ),
        ),
        const SizedBox(height: AppSizes.base),
        Container(
          padding: const EdgeInsets.symmetric(
            vertical: AppSizes.md,
            horizontal: AppSizes.sm,
          ),
          decoration: BoxDecoration(
            color: c.surfaceMuted,
            borderRadius: BorderRadius.circular(AppSizes.radiusMd),
            border: Border.all(color: c.border),
          ),
          child: Row(
            children: [
              Expanded(
                child: _nilaiBox(
                  c,
                  'Harga Penawaran',
                  _short(kr.hargaPenawaran.round()),
                  statusColor,
                ),
              ),
              Container(width: 1, height: 40, color: c.border),
              Expanded(
                child: _nilaiBox(
                  c,
                  'Estimasi Pasar',
                  _short(kr.hargaEstimasi.round()),
                  c.textPrimary,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSizes.sm),
        Container(
          padding: const EdgeInsets.all(AppSizes.md),
          decoration: BoxDecoration(
            color: statusBg,
            borderRadius: BorderRadius.circular(AppSizes.radiusMd),
            border: Border.all(color: statusColor.withValues(alpha: 0.25)),
          ),
          child: Row(
            children: [
              Icon(Icons.percent_rounded, color: statusColor, size: 20),
              const SizedBox(width: AppSizes.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Deviasi Harga',
                      style: AppTypography.captionSmall.copyWith(
                        color: c.textSecondary,
                      ),
                    ),
                    Text(
                      '$deviasiText% dari estimasi pasar',
                      style: AppTypography.caption.copyWith(
                        fontWeight: FontWeight.bold,
                        color: statusColor,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSizes.sm),
        Container(
          padding: const EdgeInsets.all(AppSizes.md),
          decoration: BoxDecoration(
            color: c.surfaceMuted,
            borderRadius: BorderRadius.circular(AppSizes.radiusMd),
            border: Border.all(color: c.border),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.lightbulb_outline_rounded, color: c.accent, size: 16),
              const SizedBox(width: AppSizes.sm),
              Expanded(
                child: Text(
                  kr.saran,
                  style: AppTypography.captionSmall.copyWith(
                    color: c.textSecondary,
                    height: 1.5,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSizes.md),
        _batasRow(
          c,
          'Batas Bawah (Murah)',
          CurrencyFormatter.formatRupiah(kr.batasWajarBawah),
          c.success,
        ),
        const SizedBox(height: 6),
        _batasRow(
          c,
          'Estimasi Nilai Tengah',
          CurrencyFormatter.formatRupiah(kr.hargaEstimasi),
          c.accent,
        ),
        const SizedBox(height: 6),
        _batasRow(
          c,
          'Batas Atas (Mahal)',
          CurrencyFormatter.formatRupiah(kr.batasWajarAtas),
          c.danger,
        ),
      ],
    );
  }

  Widget _nilaiBox(
    AppColorPalette c,
    String label,
    String value,
    Color color,
  ) {
    return Column(
      children: [
        Text(
          label,
          style: AppTypography.captionSmall.copyWith(color: c.textSecondary),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: AppTypography.caption.copyWith(
            fontWeight: FontWeight.w700,
            color: color,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }

  Widget _batasRow(
    AppColorPalette c,
    String label,
    String value,
    Color color,
  ) {
    return Row(
      children: [
        Container(
          width: 4,
          height: 20,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(width: AppSizes.sm),
        Expanded(
          child: Text(
            label,
            style: AppTypography.captionSmall.copyWith(color: c.textSecondary),
          ),
        ),
        Text(
          value,
          style: AppTypography.caption.copyWith(
            fontWeight: FontWeight.w600,
            color: c.textPrimary,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }
}

/// Halaman Cek Kewajaran Harga mandiri (Tab BottomNav dan akses cepat Beranda).
class CekKewajaranPage extends StatefulWidget {
  const CekKewajaranPage({super.key, this.showBackButton = false});

  final bool showBackButton;

  @override
  State<CekKewajaranPage> createState() => _CekKewajaranPageState();
}

class _CekKewajaranPageState extends State<CekKewajaranPage> {
  late final PropertySpecController _spec;

  @override
  void initState() {
    super.initState();
    _spec = PropertySpecController();
    _spec.loadLocations();
  }

  @override
  void dispose() {
    _spec.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Scaffold(
      backgroundColor: c.canvas,
      appBar: HousePriceAppBar(
        title: 'Cek Kewajaran',
        showBackButton: widget.showBackButton,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSizes.base),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Evaluasi Kewajaran Harga',
              style: AppTypography.headlineBold.copyWith(color: c.textPrimary),
            ),
            const SizedBox(height: AppSizes.xs),
            Text(
              'Isi spesifikasi properti dan harga penawaran penjual untuk mengetahui apakah harganya Murah, Wajar, atau Mahal.',
              style: AppTypography.bodySmall.copyWith(color: c.textSecondary),
            ),
            const SizedBox(height: AppSizes.lg),
            PropertySpecificationFormFields(controller: _spec),
            const SizedBox(height: AppSizes.lg),
            CekKewajaranSection(controller: _spec),
            const SizedBox(height: AppSizes.xxl),
          ],
        ),
      ),
    );
  }
}

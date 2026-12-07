import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../core/constants/app_sizes.dart';
import '../../../../core/constants/app_typography.dart';
import '../../../../core/theme/app_color_palette.dart';
import '../../../../core/widgets/gradient_button.dart';
import '../../../../core/widgets/house_price_logo.dart';
import '../../../../routes.dart';

/// Halaman Carousel Get Started / Onboarding.
/// Referensi: docs/docs/design-system.md § 3A – Onboarding Carousel Screen
class OnboardingPage extends StatefulWidget {
  const OnboardingPage({super.key});

  @override
  State<OnboardingPage> createState() => _OnboardingPageState();
}

class _OnboardingPageState extends State<OnboardingPage> {
  final PageController _pageController = PageController();
  int _currentPage = 0;

  static const String _onboardingKey = 'has_seen_onboarding';

  static const List<Map<String, dynamic>> _slides = [
    {
      'kind': 'valuation',
      'badge': 'Machine Learning',
      'title': 'Estimasi Harga Properti Akurat',
      'description':
          'Kalkulasi taksiran harga pasar wajar rumah di DKI Jakarta secara instan didukung model Machine Learning mutakhir.',
    },
    {
      'kind': 'kpr',
      'badge': 'Metode Anuitas',
      'title': 'Simulasi KPR Transparan',
      'description':
          'Hitung estimasi angsuran bulanan dengan metode bunga anuitas perbankan serta evaluasi rasio kapasitas bayar (DSR).',
    },
    {
      'kind': 'fairness',
      'badge': 'Cek Nilai Pasar',
      'title': 'Evaluasi Kewajaran Pasar',
      'description':
          'Bandingkan harga penawaran penjual terhadap nilai pasar wajar untuk keputusan investasi properti yang lebih aman.',
    },
  ];

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _finishOnboarding() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_onboardingKey, true);
    } catch (_) {}

    if (!mounted) return;
    Navigator.pushReplacementNamed(context, AppRoutes.main);
  }

  void _nextPage() {
    if (_currentPage < _slides.length - 1) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
    } else {
      _finishOnboarding();
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final isLastPage = _currentPage == _slides.length - 1;

    return Scaffold(
      backgroundColor: c.canvas,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        actions: [
          TextButton(
            onPressed: _finishOnboarding,
            child: Text(
              'Lewati',
              style: AppTypography.inputContent.copyWith(
                color: c.textSecondary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(width: AppSizes.sm),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: PageView.builder(
                controller: _pageController,
                itemCount: _slides.length,
                onPageChanged: (index) {
                  setState(() => _currentPage = index);
                },
                itemBuilder: (context, index) {
                  return _buildSlide(c, _slides[index]);
                },
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(AppSizes.xl),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(_slides.length, (index) {
                      final isActive = index == _currentPage;
                      return AnimatedContainer(
                        duration: const Duration(milliseconds: 250),
                        margin: const EdgeInsets.symmetric(horizontal: 4),
                        width: isActive ? 24 : 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: isActive ? c.accent : c.borderStrong,
                          borderRadius: BorderRadius.circular(4),
                        ),
                      );
                    }),
                  ),
                  const SizedBox(height: AppSizes.xl),
                  if (isLastPage)
                    GradientButton(
                      text: 'Mulai Sekarang',
                      icon: Icons.arrow_forward_rounded,
                      onPressed: _finishOnboarding,
                    )
                  else
                    Row(
                      children: [
                        if (_currentPage > 0) ...[
                          OutlinedButton(
                            onPressed: () {
                              _pageController.previousPage(
                                duration: const Duration(milliseconds: 300),
                                curve: Curves.easeInOut,
                              );
                            },
                            style: OutlinedButton.styleFrom(
                              foregroundColor: c.textPrimary,
                              side: BorderSide(color: c.borderStrong),
                              padding: const EdgeInsets.symmetric(
                                horizontal: AppSizes.lg,
                                vertical: AppSizes.base,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(
                                  AppSizes.radiusMd,
                                ),
                              ),
                            ),
                            child: const Icon(
                              Icons.arrow_back_rounded,
                              size: 20,
                            ),
                          ),
                          const SizedBox(width: AppSizes.md),
                        ],
                        Expanded(
                          child: GradientButton(
                            text: 'Lanjut',
                            icon: Icons.arrow_forward_rounded,
                            onPressed: _nextPage,
                          ),
                        ),
                      ],
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSlide(AppColorPalette c, Map<String, dynamic> slide) {
    final kind = slide['kind'] as String;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSizes.xl),
      child: Center(
        child: SingleChildScrollView(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _buildPreviewCard(c, kind),
              const SizedBox(height: AppSizes.xl),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSizes.md,
                  vertical: AppSizes.xs,
                ),
                decoration: BoxDecoration(
                  color: c.accentBg,
                  borderRadius: BorderRadius.circular(AppSizes.radiusSm),
                  border: Border.all(color: c.accent.withValues(alpha: 0.25)),
                ),
                child: Text(
                  slide['badge'] as String,
                  style: AppTypography.captionSmall.copyWith(
                    color: c.accent,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(height: AppSizes.md),
              Text(
                slide['title'] as String,
                textAlign: TextAlign.center,
                style: AppTypography.headlineBold.copyWith(
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                  color: c.textPrimary,
                ),
              ),
              const SizedBox(height: AppSizes.md),
              Text(
                slide['description'] as String,
                textAlign: TextAlign.center,
                style: AppTypography.bodyRegular.copyWith(
                  fontSize: 14,
                  color: c.textSecondary,
                  height: 1.5,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Kartu pratinjau terstruktur menggantikan lingkaran dekoratif generik.
  Widget _buildPreviewCard(AppColorPalette c, String kind) {
    return Container(
      width: double.infinity,
      constraints: const BoxConstraints(maxWidth: 300),
      padding: const EdgeInsets.all(AppSizes.base),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(AppSizes.radiusLg),
        border: Border.all(color: c.border),
        boxShadow: c.isDark
            ? null
            : [
                BoxShadow(
                  color: const Color(0xFF0B192E).withValues(alpha: 0.06),
                  blurRadius: 16,
                  offset: const Offset(0, 6),
                ),
              ],
      ),
      child: switch (kind) {
        'valuation' => _buildValuationPreview(c),
        'kpr' => _buildKprPreview(c),
        _ => _buildFairnessPreview(c),
      },
    );
  }

  Widget _buildValuationPreview(AppColorPalette c) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            const HousePriceLogo(size: 36),
            const SizedBox(width: AppSizes.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Taksiran Nilai Pasar',
                    style: AppTypography.captionSmall.copyWith(
                      color: c.textSecondary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Text(
                    'Jakarta Selatan · Kebayoran',
                    style: AppTypography.captionSmall.copyWith(
                      color: c.textHint,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSizes.md),
        Text(
          'Rp 2,85 M',
          style: AppTypography.headlineBold.copyWith(
            color: c.textPrimary,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
        const SizedBox(height: AppSizes.sm),
        Row(
          children: [
            _metricBar(c.surfaceMuted, 0.55),
            const SizedBox(width: 6),
            _metricBar(c.accent.withValues(alpha: 0.45), 0.75),
            const SizedBox(width: 6),
            _metricBar(c.accent, 1.0),
          ],
        ),
      ],
    );
  }

  Widget _metricBar(Color color, double factor) {
    return Expanded(
      child: Container(
        height: 8,
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(4),
        ),
      ),
    );
  }

  Widget _buildKprPreview(AppColorPalette c) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            Container(
              padding: const EdgeInsets.all(AppSizes.sm),
              decoration: BoxDecoration(
                color: c.accentBg,
                borderRadius: BorderRadius.circular(AppSizes.radiusSm),
              ),
              child: Icon(
                Icons.account_balance_rounded,
                size: 18,
                color: c.accent,
              ),
            ),
            const SizedBox(width: AppSizes.sm),
            Flexible(
              child: Text(
                'Simulasi Angsuran',
                style: AppTypography.caption.copyWith(
                  color: c.textPrimary,
                  fontWeight: FontWeight.w700,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSizes.md),
        Text(
          'Rp 11,4 Jt / bln',
          style: AppTypography.headlineBold.copyWith(
            color: c.textPrimary,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
        const SizedBox(height: AppSizes.sm),
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(
            value: 0.285,
            minHeight: 8,
            backgroundColor: c.surfaceMuted,
            color: c.success,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          'DSR 28,5% · Aman (≤ 40% OJK)',
          style: AppTypography.captionSmall.copyWith(
            color: c.success,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }

  Widget _buildFairnessPreview(AppColorPalette c) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                'Kewajaran Penawaran',
                style: AppTypography.caption.copyWith(
                  color: c.textPrimary,
                  fontWeight: FontWeight.w700,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: c.accentBg,
                borderRadius: BorderRadius.circular(AppSizes.radiusSm),
              ),
              child: Text(
                'Wajar',
                style: AppTypography.captionSmall.copyWith(
                  color: c.accent,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSizes.md),
        ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: SizedBox(
            height: 12,
            child: Row(
              children: [
                Expanded(child: Container(color: c.success)),
                Expanded(child: Container(color: c.accent)),
                Expanded(child: Container(color: c.danger)),
              ],
            ),
          ),
        ),
        const SizedBox(height: AppSizes.sm),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Murah',
              style: AppTypography.captionSmall.copyWith(color: c.success),
            ),
            Text(
              'Wajar (±10%)',
              style: AppTypography.captionSmall.copyWith(
                color: c.accent,
                fontWeight: FontWeight.w600,
              ),
            ),
            Text(
              'Mahal',
              style: AppTypography.captionSmall.copyWith(color: c.danger),
            ),
          ],
        ),
      ],
    );
  }
}

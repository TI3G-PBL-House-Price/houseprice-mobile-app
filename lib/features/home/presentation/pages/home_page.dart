import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../core/constants/app_sizes.dart';
import '../../../../core/constants/app_typography.dart';
import '../../../../core/session/auth_session.dart';
import '../../../../core/theme/app_color_palette.dart';
import '../../../../core/widgets/house_price_app_bar.dart';
import '../../../../routes.dart';
import '../../../notification/data/notification_service.dart';
import '../../data/market_service.dart';

/// Layar Beranda Pasar Properti (FR-MOB-01).
/// Menampilkan ringkasan rata-rata harga, tren per kota, dan statistik pasar.
class HomePage extends StatefulWidget {
  const HomePage({super.key, this.onSelectTab});

  /// Opsional: callback untuk berpindah tab BottomNavigationBar dari Beranda.
  final ValueChanged<int>? onSelectTab;

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  static final _currencyFormat = NumberFormat('#,###', 'id_ID');

  int _avgPrice = 2850000000;
  int _avgPricePerM2 = 18500000;

  bool _isLiveData = false;

  List<Map<String, dynamic>> _cityStats = const [
    {'city': 'Jakarta Selatan', 'avg': 3200000000, 'change': 5.2},
    {'city': 'Jakarta Barat', 'avg': 2100000000, 'change': 3.8},
    {'city': 'Jakarta Timur', 'avg': 1800000000, 'change': -1.5},
    {'city': 'Jakarta Utara', 'avg': 2500000000, 'change': 2.1},
    {'city': 'Jakarta Pusat', 'avg': 4100000000, 'change': 4.6},
  ];

  @override
  void initState() {
    super.initState();
    AuthSession.loginState.addListener(_handleAuthStateChanged);
    _loadLiveStatistics();
    NotificationService.refreshUnreadCount();
  }

  void _handleAuthStateChanged() {
    if (!mounted) return;
    setState(() {});
  }

  @override
  void dispose() {
    AuthSession.loginState.removeListener(_handleAuthStateChanged);
    super.dispose();
  }

  Future<void> _loadLiveStatistics() async {
    if (AuthSession.isTestMode) return;

    try {
      final records = await MarketService.fetchMarketStatistics();
      if (!mounted || records.isEmpty) return;

      final cityLevelRecords = records
          .where(
            (r) =>
                r['district'] == null ||
                r['district'].toString().trim().isEmpty,
          )
          .toList();

      final sourceRecords =
          cityLevelRecords.isNotEmpty ? cityLevelRecords : records;

      final List<Map<String, dynamic>> parsed = [];

      double weightedPriceSum = 0;
      double weightedPerSqmSum = 0;
      int totalPropertiesSum = 0;

      double simplePriceSum = 0;
      double simplePerSqmSum = 0;
      int simpleCount = 0;

      for (final item in sourceRecords) {
        final cityName = item['city']?.toString().trim() ?? '';
        final avg = (item['avg_price'] as num?)?.toDouble() ?? 0.0;
        final avgSqm = (item['avg_price_per_sqm'] as num?)?.toDouble() ?? 0.0;
        final totalProps = (item['total_properties'] as num?)?.toInt() ?? 0;

        if (cityName.isNotEmpty && avg > 0) {
          simplePriceSum += avg;
          simplePerSqmSum += avgSqm;
          simpleCount++;

          if (totalProps > 0) {
            weightedPriceSum += avg * totalProps;
            weightedPerSqmSum += avgSqm * totalProps;
            totalPropertiesSum += totalProps;
          }

          parsed.add({
            'city': cityName,
            'avg': avg.round(),
            'avg_sqm': avgSqm.round(),
            'total_properties': totalProps,
          });
        }
      }

      if (parsed.isEmpty) return;

      final overallAvgPrice = totalPropertiesSum > 0
          ? (weightedPriceSum / totalPropertiesSum).round()
          : (simpleCount > 0
              ? (simplePriceSum / simpleCount).round()
              : _avgPrice);

      final overallAvgSqm = totalPropertiesSum > 0
          ? (weightedPerSqmSum / totalPropertiesSum).round()
          : (simpleCount > 0 && simplePerSqmSum > 0
              ? (simplePerSqmSum / simpleCount).round()
              : _avgPricePerM2);

      final List<Map<String, dynamic>> updated = parsed.map((item) {
        final avg = item['avg'] as int;
        final diffPct = overallAvgPrice > 0
            ? ((avg - overallAvgPrice) / overallAvgPrice) * 100.0
            : 0.0;
        return {...item, 'change': diffPct};
      }).toList();

      if (!mounted) return;

      setState(() {
        _cityStats = updated;
        _avgPrice = overallAvgPrice;
        if (overallAvgSqm > 0) {
          _avgPricePerM2 = overallAvgSqm;
        }
        _isLiveData = true;
      });
    } catch (_) {
      // Gunakan fallback data jika request statistik gagal.
    }
  }

  String _formatBillions(int value) {
    final billions = value / 1000000000;
    if (billions >= 1) {
      return 'Rp ${billions.toStringAsFixed(2).replaceAll('.', ',')} M';
    }
    final millions = value / 1000000;
    return 'Rp ${_currencyFormat.format(millions.round())} Jt';
  }

  String _formatPerSqm(int value) {
    final millions = value / 1000000;
    return 'Rp ${millions.toStringAsFixed(1).replaceAll('.', ',')} Jt / m²';
  }

  void _openCekKewajaran() {
    if (widget.onSelectTab != null) {
      widget.onSelectTab!(2);
      return;
    }

    if (!AuthSession.isLoggedIn) {
      ScaffoldMessenger.of(context)
        ..removeCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text(
              'Silakan masuk terlebih dahulu untuk mengakses fitur Cek Kewajaran Harga.',
            ),
            duration: Duration(seconds: 2),
          ),
        );

      Navigator.pushNamed(context, AppRoutes.login).then((_) {
        if (mounted && AuthSession.isLoggedIn) {
          Navigator.pushNamed(context, AppRoutes.cekKewajaran);
        }
      });
      return;
    }

    Navigator.pushNamed(context, AppRoutes.cekKewajaran);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Scaffold(
      backgroundColor: c.canvas,
      appBar: const HousePriceAppBar(title: 'HousePrice'),
      body: RefreshIndicator(
        onRefresh: _loadLiveStatistics,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(AppSizes.base),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildHeroCard(c),
              const SizedBox(height: AppSizes.lg),
              Text(
                'Akses Cepat',
                style: AppTypography.sectionHeader.copyWith(
                  color: c.textPrimary,
                ),
              ),
              const SizedBox(height: AppSizes.sm),
              _buildQuickAccessSection(c),
              const SizedBox(height: AppSizes.lg),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Statistik Wilayah',
                    style: AppTypography.sectionHeader.copyWith(
                      color: c.textPrimary,
                    ),
                  ),
                  if (_isLiveData)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSizes.sm,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: c.successBg,
                        borderRadius: BorderRadius.circular(AppSizes.radiusSm),
                        border: Border.all(
                          color: c.success.withValues(alpha: 0.25),
                        ),
                      ),
                      child: Text(
                        'Live API',
                        style: AppTypography.captionSmall.copyWith(
                          color: c.success,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: AppSizes.xs),
              Text(
                'Rata-rata harga per kota administrasi',
                style: AppTypography.bodySmall.copyWith(color: c.textSecondary),
              ),
              const SizedBox(height: AppSizes.md),
              _buildBarChart(c),
              const SizedBox(height: AppSizes.lg),
              ..._cityStats.map((stat) => _buildCityTile(c, stat)),
              const SizedBox(height: AppSizes.xxl),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildQuickAccessSection(AppColorPalette c) {
    return Row(
      children: [
        Expanded(
          child: _buildQuickAccessCard(
            c: c,
            icon: Icons.analytics_rounded,
            title: 'Prediksi Harga',
            subtitle: 'Taksir nilai pasar ML',
            color: c.accent,
            bgColor: c.accentBg,
            onTap: () {
              if (widget.onSelectTab != null) {
                widget.onSelectTab!(1);
              } else {
                Navigator.pushNamed(context, AppRoutes.predictForm);
              }
            },
          ),
        ),
        const SizedBox(width: AppSizes.md),
        Expanded(
          child: _buildQuickAccessCard(
            c: c,
            icon: Icons.price_check_rounded,
            title: 'Cek Kewajaran',
            subtitle: 'Bandingkan penawaran',
            color: c.success,
            bgColor: c.successBg,
            onTap: _openCekKewajaran,
          ),
        ),
      ],
    );
  }

  Widget _buildQuickAccessCard({
    required AppColorPalette c,
    required IconData icon,
    required String title,
    required String subtitle,
    required Color color,
    required Color bgColor,
    required VoidCallback onTap,
  }) {
    return Material(
      color: c.surface,
      borderRadius: BorderRadius.circular(AppSizes.radiusLg),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppSizes.radiusLg),
        child: Container(
          padding: const EdgeInsets.all(AppSizes.base),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppSizes.radiusLg),
            border: Border.all(color: c.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    padding: const EdgeInsets.all(AppSizes.sm),
                    decoration: BoxDecoration(
                      color: bgColor,
                      borderRadius: BorderRadius.circular(AppSizes.radiusSm),
                    ),
                    child: Icon(icon, size: AppSizes.iconMd, color: color),
                  ),
                  Icon(
                    Icons.chevron_right_rounded,
                    size: 18,
                    color: c.textHint,
                  ),
                ],
              ),
              const SizedBox(height: AppSizes.md),
              Text(
                title,
                style: AppTypography.inputContent.copyWith(
                  fontWeight: FontWeight.w700,
                  color: c.textPrimary,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: AppTypography.captionSmall.copyWith(
                  color: c.textSecondary,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Kartu hero besar menampilkan rata-rata harga DKI Jakarta.
  Widget _buildHeroCard(AppColorPalette c) {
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
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSizes.sm,
              vertical: 4,
            ),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(AppSizes.radiusSm),
              border: Border.all(color: Colors.white.withValues(alpha: 0.14)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.location_city_rounded,
                  size: 14,
                  color: Colors.white.withValues(alpha: 0.85),
                ),
                const SizedBox(width: AppSizes.xs),
                Text(
                  'DKI Jakarta',
                  style: AppTypography.captionSmall.copyWith(
                    color: Colors.white.withValues(alpha: 0.90),
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.4,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSizes.md),
          Text(
            'Rata-Rata Harga Pasar',
            style: AppTypography.bodyRegular.copyWith(
              color: Colors.white.withValues(alpha: 0.80),
            ),
          ),
          const SizedBox(height: AppSizes.xs),
          Text(
            _formatBillions(_avgPrice),
            style: AppTypography.displayNominal.copyWith(
              color: Colors.white,
            ),
          ),
          const SizedBox(height: AppSizes.base),
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSizes.md,
              vertical: AppSizes.sm,
            ),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(AppSizes.radiusSm),
              border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.straighten_rounded,
                  size: 16,
                  color: Colors.white.withValues(alpha: 0.78),
                ),
                const SizedBox(width: AppSizes.xs),
                Text(
                  _formatPerSqm(_avgPricePerM2),
                  style: AppTypography.caption.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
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

  /// Diagram batang sederhana rata-rata harga per kota.
  Widget _buildBarChart(AppColorPalette c) {
    if (_cityStats.isEmpty) {
      return const SizedBox.shrink();
    }

    final maxVal = _cityStats
        .map((s) => s['avg'] as int)
        .reduce((a, b) => a > b ? a : b);

    return Container(
      padding: const EdgeInsets.all(AppSizes.base),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(AppSizes.radiusLg),
        border: Border.all(color: c.border),
      ),
      child: Column(
        children: _cityStats.asMap().entries.map((entry) {
          final isLast = entry.key == _cityStats.length - 1;
          final stat = entry.value;
          final avg = stat['avg'] as int;
          final fraction = maxVal > 0 ? avg / maxVal : 0.0;
          final cityName = (stat['city'] as String).replaceAll(
            'Jakarta ',
            'Jak. ',
          );

          return Padding(
            padding: EdgeInsets.only(bottom: isLast ? 0 : AppSizes.md),
            child: Row(
              children: [
                SizedBox(
                  width: 64,
                  child: Text(
                    cityName,
                    style: AppTypography.captionSmall.copyWith(
                      color: c.textSecondary,
                      fontWeight: FontWeight.w600,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: AppSizes.sm),
                Expanded(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: fraction.clamp(0.0, 1.0),
                      minHeight: 12,
                      backgroundColor: c.surfaceMuted,
                      valueColor: AlwaysStoppedAnimation<Color>(
                        c.accent.withValues(
                          alpha: 0.35 + fraction.clamp(0.0, 1.0) * 0.65,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: AppSizes.sm),
                SizedBox(
                  width: 72,
                  child: Text(
                    _formatBillions(avg),
                    textAlign: TextAlign.right,
                    style: AppTypography.captionSmall.copyWith(
                      color: c.textPrimary,
                      fontWeight: FontWeight.w600,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }

  /// Tile daftar kota dengan harga rata-rata dan persentase deviasi.
  Widget _buildCityTile(AppColorPalette c, Map<String, dynamic> stat) {
    final avg = stat['avg'] as int;
    final change = _avgPrice > 0
        ? ((avg - _avgPrice) / _avgPrice) * 100.0
        : (stat['change'] as num).toDouble();
    final isPositive = change >= 0;
    final changeText =
        '${isPositive ? '+' : '-'}${change.abs().toStringAsFixed(1).replaceAll('.', ',')}%';

    return Container(
      margin: const EdgeInsets.only(bottom: AppSizes.sm),
      padding: const EdgeInsets.all(AppSizes.base),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(AppSizes.radiusLg),
        border: Border.all(color: c.border),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(AppSizes.sm),
            decoration: BoxDecoration(
              color: c.accentBg,
              borderRadius: BorderRadius.circular(AppSizes.radiusSm),
            ),
            child: Icon(
              Icons.apartment_rounded,
              size: 22,
              color: c.accent,
            ),
          ),
          const SizedBox(width: AppSizes.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  stat['city'] as String,
                  style: AppTypography.inputContent.copyWith(
                    color: c.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  _formatBillions(avg),
                  style: AppTypography.bodySmall.copyWith(
                    color: c.textSecondary,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSizes.sm,
              vertical: AppSizes.xs,
            ),
            decoration: BoxDecoration(
              color: c.accentBg,
              borderRadius: BorderRadius.circular(AppSizes.radiusSm),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  changeText,
                  style: AppTypography.caption.copyWith(
                    color: c.accent,
                    fontWeight: FontWeight.w700,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                Text(
                  'vs rata-rata DKI',
                  style: AppTypography.captionSmall.copyWith(
                    color: c.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Alias untuk HomeScreen agar kompatibel dengan kode sebelumnya.
typedef HomeScreen = HomePage;

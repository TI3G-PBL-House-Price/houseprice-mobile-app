import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_sizes.dart';
import '../../../../core/constants/app_typography.dart';
import '../../../../core/session/auth_session.dart';
import '../../../../routes.dart';
import '../../../history/presentation/widgets/history_bottom_sheet.dart';
import '../../data/market_service.dart';
import '../../../notification/data/notification_service.dart';

/// Layar Beranda Pasar Properti (FR-MOB-01).
/// Menampilkan ringkasan rata-rata harga, tren per kota, dan statistik pasar.
/// Terintegrasi dengan endpoint `/api/v1/market-statistics` dari backend Flask.
class HomePage extends StatefulWidget {
  const HomePage({super.key, this.onSelectTab});

  /// Opsional: callback untuk berpindah tab BottomNavigationBar dari Beranda.
  final ValueChanged<int>? onSelectTab;

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  // ── Fallback Data ──────────────────────────────────────────────────────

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

  /// Memperbarui UI ketika status autentikasi berubah.
  void _handleAuthStateChanged() {
    if (!mounted) return;
    setState(() {});
  }

  @override
  void dispose() {
    AuthSession.loginState.removeListener(_handleAuthStateChanged);
    super.dispose();
  }

  /// Mengambil statistik pasar properti dari backend.
  Future<void> _loadLiveStatistics() async {
    if (AuthSession.isTestMode) return;

    try {
      final records = await MarketService.fetchMarketStatistics();

      if (!mounted || records.isEmpty) return;

      // Filter data level kota.
      final cityLevelRecords = records
          .where(
            (r) =>
                r['district'] == null ||
                r['district'].toString().trim().isEmpty,
          )
          .toList();

      final sourceRecords = cityLevelRecords.isNotEmpty
          ? cityLevelRecords
          : records;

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

      // Hitung deviasi persentase tiap kota terhadap rata-rata keseluruhan.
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

  /// Format harga ke dalam satuan miliar atau juta.
  String _formatBillions(int value) {
    final billions = value / 1000000000;

    if (billions >= 1) {
      return 'Rp ${billions.toStringAsFixed(2).replaceAll('.', ',')} M';
    }

    final millions = value / 1000000;

    return 'Rp ${_currencyFormat.format(millions.round())} Jt';
  }

  /// Format harga per meter persegi.
  String _formatPerSqm(int value) {
    final millions = value / 1000000;

    return 'Rp ${millions.toStringAsFixed(1).replaceAll('.', ',')} Jt / m²';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(AppSizes.xs + 2),
              decoration: BoxDecoration(
                gradient: AppColors.primaryGradient,
                borderRadius: BorderRadius.circular(AppSizes.radiusSm),
              ),
              child: const Icon(
                Icons.house_rounded,
                size: 20,
                color: AppColors.white,
              ),
            ),
            const SizedBox(width: AppSizes.sm),
            Text('HousePrice', style: AppTypography.sectionHeader),
          ],
        ),
        centerTitle: false,
        actions: [
          // ── Tombol Riwayat ──────────────────────────────────────────
          IconButton(
            icon: const Icon(
              Icons.history_rounded,
              color: AppColors.textSecondary,
            ),
            tooltip: 'Riwayat',
            onPressed: () {
              HistoryBottomSheet.show(context);
            },
          ),

          // ── Tombol Autentikasi dan Notifikasi ───────────────────────
          ValueListenableBuilder<bool>(
            valueListenable: AuthSession.loginState,
            builder: (context, isLoggedIn, child) {
              if (!isLoggedIn) {
                return TextButton.icon(
                  icon: const Icon(
                    Icons.login_rounded,
                    size: 18,
                    color: AppColors.primaryBlue,
                  ),
                  label: Text(
                    'Masuk',
                    style: AppTypography.caption.copyWith(
                      color: AppColors.primaryBlue,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  onPressed: () {
                    Navigator.pushNamed(context, AppRoutes.login);
                  },
                );
              }

              return ValueListenableBuilder<int>(
                valueListenable: NotificationService.unreadCountNotifier,
                builder: (context, unreadCount, _) {
                  return Stack(
                    children: [
                      IconButton(
                        icon: const Icon(
                          Icons.notifications_outlined,
                          color: AppColors.textSecondary,
                        ),
                        tooltip: 'Notifikasi',
                        onPressed: () {
                          if (widget.onSelectTab != null) {
                            widget.onSelectTab!(3);
                            return;
                          }

                          Navigator.pushNamed(context, AppRoutes.notification)
                              .then((_) {
                            if (mounted) {
                              NotificationService.refreshUnreadCount();
                            }
                          });
                        },
                      ),
                      if (unreadCount > 0)
                        Positioned(
                          right: 8,
                          top: 8,
                          child: Container(
                            padding: const EdgeInsets.all(4),
                            decoration: const BoxDecoration(
                              color: Colors.red,
                              shape: BoxShape.circle,
                            ),
                            constraints: const BoxConstraints(
                              minWidth: 18,
                              minHeight: 18,
                            ),
                            child: Text(
                              unreadCount > 99 ? '99+' : '$unreadCount',
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ),
                    ],
                  );
                },
              );
            },
          ),
        ],
      ),

      // ── Body ─────────────────────────────────────────────────────────
      body: RefreshIndicator(
        onRefresh: _loadLiveStatistics,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(AppSizes.base),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Hero Card: Rata-Rata Harga DKI Jakarta.
              _buildHeroCard(),

              const SizedBox(height: AppSizes.lg),

              // Akses Cepat: Prediksi Harga & Cek Kewajaran Harga.
              Text('Akses Cepat', style: AppTypography.sectionHeader),
              const SizedBox(height: AppSizes.sm),
              _buildQuickAccessSection(),

              const SizedBox(height: AppSizes.lg),

              // Section: Statistik Per Wilayah.
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Statistik Wilayah', style: AppTypography.sectionHeader),
                  if (_isLiveData)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSizes.sm,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.successGreenBg,
                        borderRadius: BorderRadius.circular(AppSizes.radiusSm),
                      ),
                      child: Text(
                        'Live API',
                        style: AppTypography.captionSmall.copyWith(
                          color: AppColors.successGreen,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                ],
              ),

              const SizedBox(height: AppSizes.xs),

              Text(
                'Rata-rata harga per kota administrasi',
                style: AppTypography.bodySmall,
              ),

              const SizedBox(height: AppSizes.md),

              // Bar Chart.
              _buildBarChart(),

              const SizedBox(height: AppSizes.lg),

              // Daftar Kota.
              ..._cityStats.map(_buildCityTile),

              const SizedBox(height: AppSizes.xxl),
            ],
          ),
        ),
      ),
    );
  }

  void _openCekKewajaran() {
    if (!AuthSession.isLoggedIn) {
      ScaffoldMessenger.of(context)
        ..removeCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text(
              'Silakan masuk terlebih dahulu untuk mengakses fitur Cek Kewajaran Harga.',
            ),
            backgroundColor: AppColors.primaryNavy,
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

  Widget _buildQuickAccessSection() {
    return Row(
      children: [
        Expanded(
          child: _buildQuickAccessCard(
            icon: Icons.auto_awesome_rounded,
            title: 'Prediksi Harga',
            subtitle: 'Taksir nilai pasar ML',
            color: AppColors.primaryBlue,
            bgColor: AppColors.infoBlueBg,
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
            icon: Icons.price_check_rounded,
            title: 'Cek Kewajaran',
            subtitle: 'Bandingkan penawaran',
            color: AppColors.successGreen,
            bgColor: AppColors.successGreenBg,
            onTap: _openCekKewajaran,
          ),
        ),
      ],
    );
  }

  Widget _buildQuickAccessCard({
    required IconData icon,
    required String title,
    required String subtitle,
    required Color color,
    required Color bgColor,
    required VoidCallback onTap,
  }) {
    return Material(
      color: AppColors.cardBackground,
      borderRadius: BorderRadius.circular(AppSizes.radiusLg),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppSizes.radiusLg),
        child: Container(
          padding: const EdgeInsets.all(AppSizes.base),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppSizes.radiusLg),
            boxShadow: [
              BoxShadow(
                color: AppColors.primaryNavy.withValues(alpha: 0.05),
                blurRadius: 10,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(AppSizes.sm),
                decoration: BoxDecoration(
                  color: bgColor,
                  borderRadius: BorderRadius.circular(AppSizes.radiusSm),
                ),
                child: Icon(icon, size: AppSizes.iconMd, color: color),
              ),
              const SizedBox(height: AppSizes.md),
              Text(
                title,
                style: AppTypography.inputContent.copyWith(
                  fontWeight: FontWeight.w700,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: AppTypography.captionSmall.copyWith(
                  color: AppColors.textSecondary,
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
  Widget _buildHeroCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSizes.xl),
      decoration: BoxDecoration(
        color: AppColors.primaryNavy,
        borderRadius: BorderRadius.circular(AppSizes.radiusLg),
        boxShadow: [
          BoxShadow(
            color: AppColors.primaryNavy.withValues(alpha: 0.35),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.location_city_rounded,
                size: 18,
                color: AppColors.white.withValues(alpha: 0.7),
              ),
              const SizedBox(width: AppSizes.xs),
              Text(
                'DKI Jakarta',
                style: AppTypography.caption.copyWith(
                  color: AppColors.white.withValues(alpha: 0.7),
                ),
              ),
            ],
          ),

          const SizedBox(height: AppSizes.md),

          Text(
            'Rata-Rata Harga Pasar',
            style: AppTypography.bodyRegular.copyWith(
              color: AppColors.white.withValues(alpha: 0.8),
            ),
          ),

          const SizedBox(height: AppSizes.xs),

          Text(
            _formatBillions(_avgPrice),
            style: AppTypography.displayNominal.copyWith(
              color: AppColors.white,
            ),
          ),

          const SizedBox(height: AppSizes.base),

          // Average price per m².
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSizes.md,
              vertical: AppSizes.sm,
            ),
            decoration: BoxDecoration(
              color: AppColors.white.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(AppSizes.radiusSm),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.straighten_rounded,
                  size: 16,
                  color: AppColors.white.withValues(alpha: 0.7),
                ),
                const SizedBox(width: AppSizes.xs),
                Text(
                  _formatPerSqm(_avgPricePerM2),
                  style: AppTypography.caption.copyWith(
                    color: AppColors.white,
                    fontWeight: FontWeight.w600,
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
  Widget _buildBarChart() {
    if (_cityStats.isEmpty) {
      return const SizedBox.shrink();
    }

    final maxVal = _cityStats
        .map((s) => s['avg'] as int)
        .reduce((a, b) => a > b ? a : b);

    return Container(
      padding: const EdgeInsets.all(AppSizes.base),
      decoration: BoxDecoration(
        color: AppColors.cardBackground,
        borderRadius: BorderRadius.circular(AppSizes.radiusLg),
        boxShadow: [
          BoxShadow(
            color: AppColors.primaryNavy.withValues(alpha: 0.06),
            blurRadius: 12,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: _cityStats.map((stat) {
          final fraction = maxVal > 0 ? (stat['avg'] as int) / maxVal : 0.0;

          final cityName = (stat['city'] as String).replaceAll(
            'Jakarta ',
            'Jak. ',
          );

          return Padding(
            padding: const EdgeInsets.only(bottom: AppSizes.md),
            child: Row(
              children: [
                SizedBox(
                  width: 64,
                  child: Text(
                    cityName,
                    style: AppTypography.captionSmall.copyWith(
                      color: AppColors.textSecondary,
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
                      minHeight: 14,
                      backgroundColor: AppColors.inputSurface,
                      valueColor: AlwaysStoppedAnimation<Color>(
                        AppColors.primaryBlue.withValues(
                          alpha: 0.15 + fraction.clamp(0.0, 1.0) * 0.85,
                        ),
                      ),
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
  Widget _buildCityTile(Map<String, dynamic> stat) {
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
        color: AppColors.cardBackground,
        borderRadius: BorderRadius.circular(AppSizes.radiusLg),
        boxShadow: [
          BoxShadow(
            color: AppColors.primaryNavy.withValues(alpha: 0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          // City icon.
          Container(
            padding: const EdgeInsets.all(AppSizes.sm),
            decoration: BoxDecoration(
              color: AppColors.infoBlueBg,
              borderRadius: BorderRadius.circular(AppSizes.radiusSm),
            ),
            child: const Icon(
              Icons.apartment_rounded,
              size: 22,
              color: AppColors.primaryBlue,
            ),
          ),

          const SizedBox(width: AppSizes.md),

          // City name and average price.
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(stat['city'] as String, style: AppTypography.inputContent),
                const SizedBox(height: 2),
                Text(
                  _formatBillions(avg),
                  style: AppTypography.bodySmall,
                ),
              ],
            ),
          ),

          // Change badge.
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSizes.sm,
              vertical: AppSizes.xs,
            ),
            decoration: BoxDecoration(
              color: AppColors.infoBlueBg,
              borderRadius: BorderRadius.circular(AppSizes.radiusSm),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  changeText,
                  style: AppTypography.caption.copyWith(
                    color: AppColors.primaryBlue,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  'vs rata-rata DKI',
                  style: AppTypography.captionSmall.copyWith(
                    color: AppColors.textSecondary,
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

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../core/constants/app_sizes.dart';
import '../../../../core/constants/app_typography.dart';
import '../../../../core/session/auth_session.dart';
import '../../../../core/theme/app_color_palette.dart';
import '../../../../routes.dart';
import '../../../prediction/data/prediction_service.dart';
import '../../data/history_record.dart';
import '../../data/history_storage.dart';

/// Bottom sheet daftar riwayat kalkulasi.
class HistoryBottomSheet extends StatefulWidget {
  const HistoryBottomSheet({super.key});

  static final _currencyFormat = NumberFormat('#,###', 'id_ID');

  static String _formatDate(DateTime date) {
    try {
      return DateFormat('dd MMM yyyy, HH:mm', 'id_ID').format(date);
    } catch (_) {
      const months = [
        'Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun',
        'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des',
      ];
      final month = months[date.month - 1];
      final hour = date.hour.toString().padLeft(2, '0');
      final minute = date.minute.toString().padLeft(2, '0');
      return '${date.day} $month ${date.year}, $hour:$minute';
    }
  }

  static Future<void> load() => HistoryStorage.load();

  static Future<void> addRecord({
    required String type,
    required String location,
    required int result,
    DateTime? date,
    String? remoteId,
    int? bed,
    int? bath,
    int? carport,
    double? surfaceArea,
    double? buildingArea,
    String? modelVersion,
  }) {
    return HistoryStorage.add(
      HistoryRecord(
        type: type,
        location: location,
        result: result,
        date: date ?? DateTime.now(),
        remoteId: remoteId,
        bed: bed,
        bath: bath,
        carport: carport,
        surfaceArea: surfaceArea,
        buildingArea: buildingArea,
        modelVersion: modelVersion,
      ),
    );
  }

  static Future<void> resetHistory() => HistoryStorage.reset();

  static void show(BuildContext context) {
    if (!AuthSession.isLoggedIn) {
      ScaffoldMessenger.of(context).removeCurrentSnackBar();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Silakan masuk terlebih dahulu untuk melihat riwayat kalkulasi.',
          ),
          duration: Duration(seconds: 2),
        ),
      );

      Navigator.pushNamed(context, AppRoutes.login);
      return;
    }

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const HistoryBottomSheet(),
    );
  }

  @override
  State<HistoryBottomSheet> createState() => _HistoryBottomSheetState();
}

class _HistoryBottomSheetState extends State<HistoryBottomSheet> {
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _initializeHistory();
  }

  Future<void> _initializeHistory() async {
    await HistoryStorage.load();
    if (!mounted) return;
    setState(() => _isLoading = false);
    await _syncCloudHistory();
  }

  Future<void> _syncCloudHistory() async {
    if (AuthSession.isTestMode ||
        !AuthSession.isLoggedIn ||
        AuthSession.token == null ||
        AuthSession.token!.startsWith('mock_')) {
      return;
    }

    try {
      final remoteItems =
          await PredictionService.tryFetchPredictionHistory(limit: 20);
      if (!mounted || !AuthSession.isLoggedIn || remoteItems == null) return;

      final cloudRecords = <HistoryRecord>[];

      for (final item in remoteItems) {
        final city = item['city']?.toString() ?? '';
        final district = item['district']?.toString() ?? '';
        final price = (item['predicted_price'] as num?)?.round() ?? 0;

        if (city.isEmpty || price <= 0) continue;

        final createdAtRaw = item['created_at']?.toString();
        final date = createdAtRaw != null
            ? (DateTime.tryParse(createdAtRaw)?.toLocal() ?? DateTime.now())
            : DateTime.now();

        final location = district.isEmpty ? city : '$city - $district';

        cloudRecords.add(
          HistoryRecord(
            type: 'prediksi',
            location: location,
            result: price,
            date: date,
            remoteId: item['id']?.toString(),
            bed: (item['bed'] as num?)?.toInt(),
            bath: (item['bath'] as num?)?.toInt(),
            carport: (item['carport'] as num?)?.toInt(),
            surfaceArea: (item['surface_area'] as num?)?.toDouble(),
            buildingArea: (item['building_area'] as num?)?.toDouble(),
            modelVersion: item['model_version']?.toString(),
          ),
        );
      }

      await HistoryStorage.replacePredictionRecords(cloudRecords);
      if (mounted) setState(() {});
    } catch (_) {}
  }

  Future<void> _removeRecord(HistoryRecord record) async {
    await HistoryStorage.remove(record);
    if (!mounted) return;
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final records = HistoryStorage.records;

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.70,
      ),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(AppSizes.radiusXl),
        ),
        border: Border(top: BorderSide(color: c.border)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            margin: const EdgeInsets.symmetric(vertical: AppSizes.md),
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: c.textHint.withValues(alpha: 0.35),
              borderRadius: BorderRadius.circular(AppSizes.radiusSm),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSizes.base),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(AppSizes.sm),
                  decoration: BoxDecoration(
                    color: c.accentBg,
                    borderRadius: BorderRadius.circular(AppSizes.radiusSm),
                  ),
                  child: Icon(
                    Icons.history_rounded,
                    size: AppSizes.iconMd,
                    color: c.accent,
                  ),
                ),
                const SizedBox(width: AppSizes.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Riwayat Kalkulasi',
                        style: AppTypography.sectionHeader.copyWith(
                          color: c.textPrimary,
                        ),
                      ),
                      Text(
                        '${records.length} catatan tersimpan',
                        style: AppTypography.captionSmall.copyWith(
                          color: c.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: Icon(Icons.close_rounded, color: c.textHint),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
          ),
          Divider(height: AppSizes.base, color: c.border),
          Flexible(
            child: _isLoading
                ? const Center(
                    child: Padding(
                      padding: EdgeInsets.all(AppSizes.xxl),
                      child: CircularProgressIndicator(),
                    ),
                  )
                : records.isEmpty
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(AppSizes.xxl),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.history_toggle_off_rounded,
                                size: 48,
                                color: c.textHint.withValues(alpha: 0.55),
                              ),
                              const SizedBox(height: AppSizes.md),
                              Text(
                                'Belum ada riwayat',
                                style: AppTypography.bodyRegular.copyWith(
                                  color: c.textSecondary,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: AppSizes.xs),
                              Text(
                                'Lakukan estimasi harga atau simulasi KPR untuk melihat riwayat',
                                textAlign: TextAlign.center,
                                style: AppTypography.captionSmall.copyWith(
                                  color: c.textHint,
                                ),
                              ),
                            ],
                          ),
                        ),
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSizes.base,
                          vertical: AppSizes.sm,
                        ),
                        itemCount: records.length,
                        separatorBuilder: (_, _) =>
                            const SizedBox(height: AppSizes.sm),
                        itemBuilder: (_, index) {
                          final record = records[index];

                          return Dismissible(
                            key: ObjectKey(record),
                            direction: DismissDirection.endToStart,
                            background: Container(
                              alignment: Alignment.centerRight,
                              padding: const EdgeInsets.only(
                                right: AppSizes.base,
                              ),
                              decoration: BoxDecoration(
                                color: c.danger,
                                borderRadius: BorderRadius.circular(
                                  AppSizes.radiusMd,
                                ),
                              ),
                              child: const Icon(
                                Icons.delete_rounded,
                                color: Colors.white,
                              ),
                            ),
                            onDismissed: (_) => _removeRecord(record),
                            child: _buildHistoryTile(c, record),
                          );
                        },
                      ),
          ),
        ],
      ),
    );
  }

  String? _formatSpecs(HistoryRecord item) {
    if (!item.isPrediction) return null;

    final parts = <String>[];
    String fmtArea(double v) =>
        v == v.roundToDouble() ? v.round().toString() : v.toStringAsFixed(1);

    if (item.surfaceArea != null && item.surfaceArea! > 0) {
      parts.add('LT ${fmtArea(item.surfaceArea!)} m²');
    }
    if (item.buildingArea != null && item.buildingArea! > 0) {
      parts.add('LB ${fmtArea(item.buildingArea!)} m²');
    }
    if (item.bed != null) parts.add('${item.bed} KT');
    if (item.bath != null) parts.add('${item.bath} KM');
    if (parts.isEmpty) return null;
    return parts.join(' · ');
  }

  Widget _buildHistoryTile(AppColorPalette c, HistoryRecord item) {
    final isPrediction = item.isPrediction;
    final specsSummary = _formatSpecs(item);

    return Container(
      padding: const EdgeInsets.all(AppSizes.md),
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
              color: isPrediction ? c.accentBg : c.successBg,
              borderRadius: BorderRadius.circular(AppSizes.radiusSm),
            ),
            child: Icon(
              isPrediction
                  ? Icons.home_rounded
                  : Icons.account_balance_rounded,
              size: AppSizes.iconSm,
              color: isPrediction ? c.accent : c.success,
            ),
          ),
          const SizedBox(width: AppSizes.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.location,
                  style: AppTypography.caption.copyWith(
                    fontWeight: FontWeight.w600,
                    color: c.textPrimary,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                if (specsSummary != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    specsSummary,
                    style: AppTypography.captionSmall.copyWith(
                      color: c.textSecondary,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
                const SizedBox(height: AppSizes.xs / 2),
                Text(
                  HistoryBottomSheet._formatDate(item.date),
                  style: AppTypography.captionSmall.copyWith(color: c.textHint),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSizes.sm),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                isPrediction
                    ? 'Rp ${(item.result / 1000000000).toStringAsFixed(2)} M'
                    : 'Rp ${HistoryBottomSheet._currencyFormat.format(item.result)} / bln',
                style: AppTypography.caption.copyWith(
                  fontWeight: FontWeight.w700,
                  color: c.textPrimary,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              const SizedBox(height: AppSizes.xs / 2),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: isPrediction ? c.accentBg : c.successBg,
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  isPrediction ? 'Estimasi' : 'KPR',
                  style: AppTypography.captionSmall.copyWith(
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    color: isPrediction ? c.accent : c.success,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

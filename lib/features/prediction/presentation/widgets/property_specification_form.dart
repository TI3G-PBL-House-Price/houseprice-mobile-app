import 'package:flutter/material.dart';

import '../../../../core/constants/app_sizes.dart';
import '../../../../core/constants/app_typography.dart';
import '../../../../core/network/api_constants.dart';
import '../../../../core/session/auth_session.dart';
import '../../../../core/theme/app_color_palette.dart';
import '../../../../core/widgets/custom_text_field.dart';
import '../../../../core/widgets/section_card.dart';
import '../../../home/data/market_service.dart';
import '../../data/prediction_result_data.dart';
import '../../data/prediction_service.dart';

/// Data spesifikasi properti yang sudah lolos validasi.
class PropertySpecInput {
  const PropertySpecInput({
    required this.city,
    required this.district,
    required this.landArea,
    required this.buildingArea,
    required this.bed,
    required this.bath,
    required this.carport,
  });

  final String city;
  final String district;
  final double landArea;
  final double buildingArea;
  final int bed;
  final int bath;
  final int carport;
}

/// Hasil validasi: berisi [error] (pesan) ATAU [input] (data valid).
class PropertySpecValidation {
  const PropertySpecValidation.error(this.error) : input = null;
  const PropertySpecValidation.ok(this.input) : error = null;

  final String? error;
  final PropertySpecInput? input;
}

/// Menyimpan state form spesifikasi properti agar bisa dipakai bersama oleh
/// halaman Prediksi Harga dan Cek Kewajaran Harga.
class PropertySpecController extends ChangeNotifier {
  PropertySpecController() {
    bedController = TextEditingController(text: '3');
    bathController = TextEditingController(text: '2');
    carportController = TextEditingController(text: '1');
    landAreaController = TextEditingController(text: '140');
    buildingAreaController = TextEditingController(text: '120');
  }

  late final TextEditingController bedController;
  late final TextEditingController bathController;
  late final TextEditingController carportController;
  late final TextEditingController landAreaController;
  late final TextEditingController buildingAreaController;

  List<String> kotaOptions = MarketService.defaultCities;
  Map<String, List<String>> kecamatanMap = MarketService.defaultDistrictMap;

  String? selectedKota;
  String? selectedKecamatan;

  bool _disposed = false;

  String? get safeKota => kotaOptions.contains(selectedKota) ? selectedKota : null;

  List<String> get availableDistricts {
    final kota = safeKota;
    if (kota != null && kecamatanMap.containsKey(kota)) {
      return kecamatanMap[kota]!;
    }
    return <String>[];
  }

  String? get safeKecamatan =>
      availableDistricts.contains(selectedKecamatan) ? selectedKecamatan : null;

  void selectKota(String? value) {
    selectedKota = value;
    selectedKecamatan = null;
    notifyListeners();
  }

  void selectKecamatan(String? value) {
    selectedKecamatan = value;
    notifyListeners();
  }

  /// Memuat master lokasi dari backend (`GET /api/v1/locations`).
  Future<void> loadLocations() async {
    if (AuthSession.isTestMode) return;
    try {
      final res = await MarketService.fetchLocations();
      if (_disposed) return;
      final cities = res['cities'] as List<String>?;
      final districtMap = res['districtMap'] as Map<String, List<String>>?;
      if (cities != null && cities.isNotEmpty && districtMap != null) {
        kotaOptions = cities;
        kecamatanMap = districtMap;
        if (selectedKota != null && !kotaOptions.contains(selectedKota)) {
          selectedKota = null;
          selectedKecamatan = null;
        } else if (selectedKota != null && selectedKecamatan != null) {
          final districts = kecamatanMap[selectedKota] ?? [];
          if (!districts.contains(selectedKecamatan)) {
            selectedKecamatan = null;
          }
        }
        notifyListeners();
      }
    } catch (_) {}
  }

  /// Validasi seluruh field spesifikasi properti.
  PropertySpecValidation validate() {
    if (selectedKota == null || selectedKecamatan == null) {
      return const PropertySpecValidation.error(
        'Pilih Kota Administrasi dan Kecamatan terlebih dahulu',
      );
    }

    final landText = landAreaController.text.trim().replaceAll(',', '.');
    final buildingText = buildingAreaController.text.trim().replaceAll(',', '.');

    final landArea = double.tryParse(landText);
    final buildingArea = double.tryParse(buildingText);
    final bed = int.tryParse(bedController.text.trim());
    final bath = int.tryParse(bathController.text.trim());
    final carport = int.tryParse(carportController.text.trim());

    if (landArea == null || landArea < 1) {
      return const PropertySpecValidation.error(
        'Luas tanah harus berupa angka dan minimal 1 m²',
      );
    }
    if (buildingArea == null || buildingArea < 1) {
      return const PropertySpecValidation.error(
        'Luas bangunan harus berupa angka dan minimal 1 m²',
      );
    }
    if (bed == null || bed < 0 || bath == null || bath < 0 || carport == null || carport < 0) {
      return const PropertySpecValidation.error(
        'Jumlah kamar dan carport harus berupa bilangan bulat (>= 0)',
      );
    }

    return PropertySpecValidation.ok(
      PropertySpecInput(
        city: selectedKota!,
        district: selectedKecamatan!,
        landArea: landArea,
        buildingArea: buildingArea,
        bed: bed,
        bath: bath,
        carport: carport,
      ),
    );
  }

  @override
  void dispose() {
    _disposed = true;
    bedController.dispose();
    bathController.dispose();
    carportController.dispose();
    landAreaController.dispose();
    buildingAreaController.dispose();
    super.dispose();
  }
}

/// Data prediksi instan untuk lingkungan unit/widget test.
PredictionResultData buildTestPrediction(PropertySpecInput input) {
  return PredictionResultData.sample.copyWith(
    city: input.city,
    district: input.district,
    landArea: input.landArea.round(),
    buildingArea: input.buildingArea.round(),
    bedrooms: input.bed,
    bathrooms: input.bath,
    garage: input.carport,
  );
}

/// Estimasi offline saat server tidak dapat dihubungi.
PredictionResultData buildOfflinePrediction(PropertySpecInput input) {
  return PredictionService.offlineFallback(
    city: input.city,
    district: input.district,
    surfaceArea: input.landArea,
    buildingArea: input.buildingArea,
    bed: input.bed,
    bath: input.bath,
    carport: input.carport,
  );
}

/// Dialog gagal terhubung ke backend, dengan opsi estimasi offline.
void showPredictionConnectionErrorDialog({
  required BuildContext context,
  required String errorMessage,
  required VoidCallback onUseOffline,
}) {
  showDialog(
    context: context,
    builder: (ctx) {
      final c = ctx.colors;
      return AlertDialog(
        title: Row(
          children: [
            Icon(Icons.wifi_off_rounded, color: c.danger),
            const SizedBox(width: AppSizes.sm),
            const Expanded(child: Text('Koneksi Backend API')),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Gagal terhubung ke server API Machine Learning. Pastikan server aktif dan URL API sudah sesuai:',
              style: TextStyle(fontSize: 14, color: c.textSecondary),
            ),
            const SizedBox(height: AppSizes.sm),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(AppSizes.sm),
              decoration: BoxDecoration(
                color: c.surfaceMuted,
                borderRadius: BorderRadius.circular(AppSizes.radiusSm),
                border: Border.all(color: c.border),
              ),
              child: SelectableText(
                ApiConstants.baseUrl,
                style: AppTypography.captionSmall.copyWith(
                  fontFamily: 'monospace',
                  fontWeight: FontWeight.bold,
                  color: c.textPrimary,
                ),
              ),
            ),
            const SizedBox(height: AppSizes.sm),
            Text(
              'Detail: $errorMessage',
              style: AppTypography.captionSmall.copyWith(color: c.textHint),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Tutup'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(ctx);
              onUseOffline();
            },
            child: const Text('Estimasi Offline'),
          ),
        ],
      );
    },
  );
}

/// Form spesifikasi properti (3 seksi): Wilayah, Tata Ruang, Dimensi Luas.
class PropertySpecificationFormFields extends StatelessWidget {
  const PropertySpecificationFormFields({super.key, required this.controller});

  final PropertySpecController controller;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SectionCard(
              icon: Icons.location_on_rounded,
              title: 'Wilayah & Lokasi',
              badge: 'DKI Jakarta',
              children: [
                _buildDropdown(
                  c: c,
                  label: 'Kota Administrasi',
                  hint: 'Pilih kota',
                  value: controller.safeKota,
                  items: controller.kotaOptions,
                  icon: Icons.location_city_rounded,
                  onChanged: controller.selectKota,
                ),
                const SizedBox(height: AppSizes.md),
                _buildDropdown(
                  c: c,
                  label: 'Kecamatan',
                  hint: controller.safeKota == null
                      ? 'Pilih kota terlebih dahulu'
                      : 'Pilih kecamatan',
                  value: controller.safeKecamatan,
                  items: controller.availableDistricts,
                  icon: Icons.map_rounded,
                  onChanged: controller.safeKota != null
                      ? controller.selectKecamatan
                      : null,
                ),
              ],
            ),
            SectionCard(
              icon: Icons.grid_view_rounded,
              title: 'Tata Ruang & Fasilitas',
              badge: 'Spesifikasi',
              children: [
                CustomTextField(
                  semanticsId: 'spec_bedrooms_input',
                  label: 'Jumlah Kamar Tidur',
                  hint: 'Contoh: 3',
                  prefixIcon: Icons.bed_rounded,
                  controller: controller.bedController,
                  keyboardType: TextInputType.number,
                ),
                const SizedBox(height: AppSizes.md),
                CustomTextField(
                  semanticsId: 'spec_bathrooms_input',
                  label: 'Jumlah Kamar Mandi',
                  hint: 'Contoh: 2',
                  prefixIcon: Icons.shower_rounded,
                  controller: controller.bathController,
                  keyboardType: TextInputType.number,
                ),
                const SizedBox(height: AppSizes.md),
                CustomTextField(
                  semanticsId: 'spec_garage_input',
                  label: 'Kapasitas Garasi / Carport',
                  hint: 'Contoh: 1',
                  prefixIcon: Icons.directions_car_rounded,
                  controller: controller.carportController,
                  keyboardType: TextInputType.number,
                ),
              ],
            ),
            SectionCard(
              icon: Icons.square_foot_rounded,
              title: 'Dimensi Luas',
              badge: 'Metric (m\u00B2)',
              children: [
                CustomTextField(
                  semanticsId: 'spec_land_area_input',
                  label: 'Luas Tanah',
                  hint: 'Contoh: 140',
                  prefixIcon: Icons.crop_landscape_rounded,
                  suffixText: 'm\u00B2',
                  helperText: 'Min. 1 m\u00B2',
                  controller: controller.landAreaController,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                ),
                const SizedBox(height: AppSizes.md),
                CustomTextField(
                  semanticsId: 'spec_building_area_input',
                  label: 'Luas Bangunan',
                  hint: 'Contoh: 120',
                  prefixIcon: Icons.home_rounded,
                  suffixText: 'm\u00B2',
                  helperText: 'Akumulasi seluruh lantai',
                  controller: controller.buildingAreaController,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                ),
              ],
            ),
          ],
        );
      },
    );
  }

  Widget _buildDropdown({
    required AppColorPalette c,
    required String label,
    required String hint,
    required String? value,
    required List<String> items,
    required IconData icon,
    ValueChanged<String?>? onChanged,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: AppTypography.caption.copyWith(
            color: c.textSecondary,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: AppSizes.xs),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: AppSizes.md),
          decoration: BoxDecoration(
            color: c.surfaceMuted,
            borderRadius: BorderRadius.circular(AppSizes.radiusMd),
            border: Border.all(color: c.border),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              isExpanded: true,
              value: value,
              hint: Row(
                children: [
                  Icon(icon, size: AppSizes.iconMd, color: c.textHint),
                  const SizedBox(width: AppSizes.sm),
                  Expanded(
                    child: Text(
                      hint,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.bodyRegular.copyWith(
                        color: c.textHint,
                      ),
                    ),
                  ),
                ],
              ),
              icon: Icon(
                Icons.keyboard_arrow_down_rounded,
                color: c.textHint,
              ),
              dropdownColor: c.surface,
              borderRadius: BorderRadius.circular(AppSizes.radiusMd),
              style: AppTypography.inputContent.copyWith(color: c.textPrimary),
              items: items
                  .map(
                    (item) => DropdownMenuItem(
                      value: item,
                      child: Row(
                        children: [
                          Icon(icon, size: AppSizes.iconMd, color: c.accent),
                          const SizedBox(width: AppSizes.sm),
                          Expanded(
                            child: Text(item, overflow: TextOverflow.ellipsis),
                          ),
                        ],
                      ),
                    ),
                  )
                  .toList(),
              onChanged: onChanged,
            ),
          ),
        ),
      ],
    );
  }
}

import 'package:flutter/material.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_sizes.dart';
import '../../../../core/constants/app_typography.dart';
import '../../../../core/failures.dart';
import '../../../../core/network/api_constants.dart';
import '../../../../core/session/auth_session.dart';
import '../../../../core/widgets/custom_text_field.dart';
import '../../../../core/widgets/gradient_button.dart';
import '../../../../core/widgets/section_card.dart';
import '../../../../routes.dart';
import '../../../history/presentation/widgets/history_bottom_sheet.dart';
import '../../../home/data/market_service.dart';
import '../../data/prediction_result_data.dart';
import '../../data/prediction_service.dart';
import 'result_page.dart';

/// Layar Form Prediksi ML (FR-MOB-02).
/// Form input parameter properti yang terhubung langsung ke inferensi Flask API ML v2.
class PredictFormPage extends StatefulWidget {
  const PredictFormPage({super.key});

  @override
  State<PredictFormPage> createState() => _PredictFormPageState();
}

class _PredictFormPageState extends State<PredictFormPage> {
  // Opsi wilayah (default fallback, diperbarui secara dinamis via MarketService)
  List<String> _kotaOptions = MarketService.defaultCities;
  Map<String, List<String>> _kecamatanMap = MarketService.defaultDistrictMap;

  String? _selectedKota;
  String? _selectedKecamatan;

  // Controllers untuk parameter properti input model
  late final TextEditingController _bedController;
  late final TextEditingController _bathController;
  late final TextEditingController _carportController;
  late final TextEditingController _landAreaController;
  late final TextEditingController _buildingAreaController;

  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _bedController = TextEditingController(text: '3');
    _bathController = TextEditingController(text: '2');
    _carportController = TextEditingController(text: '1');
    _landAreaController = TextEditingController(text: '140');
    _buildingAreaController = TextEditingController(text: '120');

    _loadMasterLocations();
  }

  @override
  void dispose() {
    _bedController.dispose();
    _bathController.dispose();
    _carportController.dispose();
    _landAreaController.dispose();
    _buildingAreaController.dispose();
    super.dispose();
  }

  /// Memuat referensi master lokasi aktif dari Flask Backend (`GET /api/v1/locations`).
  Future<void> _loadMasterLocations() async {
    if (AuthSession.isTestMode) return;
    try {
      final res = await MarketService.fetchLocations();
      if (!mounted) return;
      final cities = res['cities'] as List<String>?;
      final districtMap = res['districtMap'] as Map<String, List<String>>?;
      if (cities != null && cities.isNotEmpty && districtMap != null) {
        setState(() {
          _kotaOptions = cities;
          _kecamatanMap = districtMap;
          if (_selectedKota != null && !_kotaOptions.contains(_selectedKota)) {
            _selectedKota = null;
            _selectedKecamatan = null;
          } else if (_selectedKota != null && _selectedKecamatan != null) {
            final districts = _kecamatanMap[_selectedKota] ?? [];
            if (!districts.contains(_selectedKecamatan)) {
              _selectedKecamatan = null;
            }
          }
        });
      }
    } catch (_) {}
  }

  void _showValidationError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).removeCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: AppColors.alertRed,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  /// Eksekusi estimasi ML lalu membuka halaman hasil prediksi.
  Future<void> _handlePredict() async {
    if (_selectedKota == null || _selectedKecamatan == null) {
      _showValidationError('Pilih Kota Administrasi dan Kecamatan terlebih dahulu');
      return;
    }

    final landText = _landAreaController.text.trim().replaceAll(',', '.');
    final buildingText = _buildingAreaController.text.trim().replaceAll(',', '.');
    final bedText = _bedController.text.trim();
    final bathText = _bathController.text.trim();
    final carportText = _carportController.text.trim();

    final landArea = double.tryParse(landText);
    final buildingArea = double.tryParse(buildingText);
    final bed = int.tryParse(bedText);
    final bath = int.tryParse(bathText);
    final carport = int.tryParse(carportText);

    if (landArea == null || landArea < 1) {
      _showValidationError('Luas tanah harus berupa angka dan minimal 1 m²');
      return;
    }
    if (buildingArea == null || buildingArea < 1) {
      _showValidationError('Luas bangunan harus berupa angka dan minimal 1 m²');
      return;
    }
    if (bed == null || bed < 0 || bath == null || bath < 0 || carport == null || carport < 0) {
      _showValidationError('Jumlah kamar dan carport harus berupa bilangan bulat (>= 0)');
      return;
    }

    setState(() => _isLoading = true);

    // Di lingkungan unit/widget test, gunakan jalur mock instan
    if (AuthSession.isTestMode) {
      final sample = PredictionResultData.sample;
      final data = sample.copyWith(
        city: _selectedKota,
        district: _selectedKecamatan ?? '-',
        landArea: landArea.round(),
        buildingArea: buildingArea.round(),
        bedrooms: bed,
        bathrooms: bath,
        garage: carport,
      );

      HistoryBottomSheet.addRecord(
        type: 'prediksi',
        location: '${data.city} - ${data.district}',
        result: data.midPrice,
      );
      if (!mounted) return;
      setState(() => _isLoading = false);
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => ResultPage(data: data, autoSaved: true)),
      );
      return;
    }

    // Jalur produksi: Panggil REST API Flask POST /api/v1/predict
    try {
      final resultData = await PredictionService.predictPrice(
        city: _selectedKota!,
        district: _selectedKecamatan!,
        surfaceArea: landArea,
        buildingArea: buildingArea,
        bed: bed,
        bath: bath,
        carport: carport,
      );

      // Halaman bisa saja sudah ditutup saat request berjalan
      if (!mounted) return;

      // Simpan ke riwayat kalkulasi lokal
      HistoryBottomSheet.addRecord(
        type: 'prediksi',
        location: '${resultData.city} - ${resultData.district}',
        result: resultData.midPrice,
      );

      setState(() => _isLoading = false);

      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => ResultPage(data: resultData, autoSaved: true)),
      );
    } on AuthFailure {
      await AuthSession.clearLocalSession();
      if (!mounted) return;
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(context).removeCurrentSnackBar();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Sesi telah berakhir. Silakan masuk kembali.'),
          backgroundColor: AppColors.alertRed,
          duration: Duration(seconds: 3),
        ),
      );
      Navigator.pushNamed(context, AppRoutes.login);
    } on ValidationFailure catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      _showValidationError(e.message);
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);

      _showConnectionErrorDialog(
        errorMessage: e.toString(),
        onUseOffline: () {
          if (!mounted) return;
          final fallbackData = PredictionService.offlineFallback(
            city: _selectedKota!,
            district: _selectedKecamatan!,
            surfaceArea: landArea,
            buildingArea: buildingArea,
            bed: bed,
            bath: bath,
            carport: carport,
          );

          HistoryBottomSheet.addRecord(
            type: 'prediksi',
            location: '${fallbackData.city} - ${fallbackData.district}',
            result: fallbackData.midPrice,
          );
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => ResultPage(data: fallbackData, autoSaved: true)),
          );
        },
      );
    }
  }

  void _showConnectionErrorDialog({
    required String errorMessage,
    required VoidCallback onUseOffline,
  }) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.wifi_off_rounded, color: AppColors.alertRed),
            SizedBox(width: AppSizes.sm),
            Expanded(child: Text('Koneksi Backend API')),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Gagal terhubung ke server API Machine Learning. Pastikan server aktif dan URL API sudah sesuai:',
              style: TextStyle(fontSize: 14),
            ),
            const SizedBox(height: AppSizes.sm),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(AppSizes.sm),
              decoration: BoxDecoration(
                color: AppColors.inputSurface,
                borderRadius: BorderRadius.circular(AppSizes.radiusSm),
              ),
              child: SelectableText(
                ApiConstants.baseUrl,
                style: AppTypography.captionSmall.copyWith(
                  fontFamily: 'monospace',
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            const SizedBox(height: AppSizes.sm),
            Text(
              'Detail: $errorMessage',
              style: AppTypography.captionSmall.copyWith(color: AppColors.textHint),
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
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primaryBlue,
              foregroundColor: AppColors.white,
            ),
            child: const Text('Estimasi Offline'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final safeKota = _kotaOptions.contains(_selectedKota) ? _selectedKota : null;
    final availableDistricts =
        (safeKota != null && _kecamatanMap.containsKey(safeKota))
            ? _kecamatanMap[safeKota]!
            : <String>[];
    final safeKecamatan =
        availableDistricts.contains(_selectedKecamatan) ? _selectedKecamatan : null;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text('Estimasi Harga', style: AppTypography.sectionHeader),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSizes.base),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Text(
              'Estimasi Biaya Properti',
              style: AppTypography.headlineBold,
            ),
            const SizedBox(height: AppSizes.xs),
            Text(
              'Masukkan spesifikasi properti untuk mendapatkan estimasi harga pasar dari model Machine Learning',
              style: AppTypography.bodySmall,
            ),
            const SizedBox(height: AppSizes.lg),

            // Seksi 1: Wilayah & Lokasi
            SectionCard(
              icon: Icons.location_on_rounded,
              title: 'Wilayah & Lokasi',
              badge: 'DKI Jakarta',
              children: [
                _buildDropdown(
                  label: 'Kota Administrasi',
                  hint: 'Pilih kota',
                  value: safeKota,
                  items: _kotaOptions,
                  icon: Icons.location_city_rounded,
                  onChanged: (val) {
                    setState(() {
                      _selectedKota = val;
                      _selectedKecamatan = null;
                    });
                  },
                ),
                const SizedBox(height: AppSizes.md),
                _buildDropdown(
                  label: 'Kecamatan',
                  hint: safeKota == null
                      ? 'Pilih kota terlebih dahulu'
                      : 'Pilih kecamatan',
                  value: safeKecamatan,
                  items: availableDistricts,
                  icon: Icons.map_rounded,
                  onChanged: safeKota != null
                      ? (val) => setState(() => _selectedKecamatan = val)
                      : null,
                ),
              ],
            ),

            // Seksi 2: Tata Ruang, Kamar & Garasi
            SectionCard(
              icon: Icons.grid_view_rounded,
              title: 'Tata Ruang & Fasilitas',
              badge: 'Spesifikasi',
              children: [
                CustomTextField(
                  label: 'Jumlah Kamar Tidur',
                  hint: 'Contoh: 3',
                  prefixIcon: Icons.bed_rounded,
                  controller: _bedController,
                  keyboardType: TextInputType.number,
                ),
                const SizedBox(height: AppSizes.md),
                CustomTextField(
                  label: 'Jumlah Kamar Mandi',
                  hint: 'Contoh: 2',
                  prefixIcon: Icons.shower_rounded,
                  controller: _bathController,
                  keyboardType: TextInputType.number,
                ),
                const SizedBox(height: AppSizes.md),
                CustomTextField(
                  label: 'Kapasitas Garasi / Carport',
                  hint: 'Contoh: 1',
                  prefixIcon: Icons.directions_car_rounded,
                  controller: _carportController,
                  keyboardType: TextInputType.number,
                ),
              ],
            ),

            // Seksi 3: Dimensi Luas
            SectionCard(
              icon: Icons.square_foot_rounded,
              title: 'Dimensi Luas',
              badge: 'Metric (m\u00B2)',
              children: [
                CustomTextField(
                  label: 'Luas Tanah',
                  hint: 'Contoh: 140',
                  prefixIcon: Icons.crop_landscape_rounded,
                  suffixText: 'm\u00B2',
                  helperText: 'Min. 1 m\u00B2',
                  controller: _landAreaController,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                ),
                const SizedBox(height: AppSizes.md),
                CustomTextField(
                  label: 'Luas Bangunan',
                  hint: 'Contoh: 120',
                  prefixIcon: Icons.home_rounded,
                  suffixText: 'm\u00B2',
                  helperText: 'Akumulasi seluruh lantai',
                  controller: _buildingAreaController,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                ),
              ],
            ),

            const SizedBox(height: AppSizes.lg),

            // Tombol CTA prediksi
            GradientButton(
              text: _isLoading ? 'Menghitung Estimasi...' : 'Prediksi Harga',
              icon: _isLoading ? null : Icons.auto_awesome_rounded,
              onPressed: _isLoading ? null : _handlePredict,
            ),

            const SizedBox(height: AppSizes.xxl),
          ],
        ),
      ),
    );
  }

  /// Builder dropdown dalam container bergaya input surface.
  Widget _buildDropdown({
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
        Text(label, style: AppTypography.caption.copyWith(
          color: AppColors.textSecondary,
          fontWeight: FontWeight.w600,
        )),
        const SizedBox(height: AppSizes.xs),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: AppSizes.md),
          decoration: BoxDecoration(
            color: AppColors.inputSurface,
            borderRadius: BorderRadius.circular(AppSizes.radiusMd),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              isExpanded: true,
              value: value,
              hint: Row(
                children: [
                  Icon(icon, size: AppSizes.iconMd, color: AppColors.textHint),
                  const SizedBox(width: AppSizes.sm),
                  Text(hint, style: AppTypography.bodyRegular.copyWith(
                    color: AppColors.textHint,
                  )),
                ],
              ),
              icon: const Icon(Icons.keyboard_arrow_down_rounded, color: AppColors.textHint),
              dropdownColor: AppColors.cardBackground,
              borderRadius: BorderRadius.circular(AppSizes.radiusMd),
              style: AppTypography.inputContent,
              items: items.map((item) => DropdownMenuItem(
                value: item,
                child: Row(
                  children: [
                    Icon(icon, size: AppSizes.iconMd, color: AppColors.primaryBlue),
                    const SizedBox(width: AppSizes.sm),
                    Expanded(child: Text(item, overflow: TextOverflow.ellipsis)),
                  ],
                ),
              )).toList(),
              onChanged: onChanged,
            ),
          ),
        ),
      ],
    );
  }
}

/// Alias PredictFormScreen agar kompatibel dengan penamaan lama.
typedef PredictFormScreen = PredictFormPage;

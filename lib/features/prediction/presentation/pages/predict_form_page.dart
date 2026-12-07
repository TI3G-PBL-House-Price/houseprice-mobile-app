import 'package:flutter/material.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_sizes.dart';
import '../../../../core/constants/app_typography.dart';
import '../../../../core/failures.dart';
import '../../../../core/session/auth_session.dart';
import '../../../../core/widgets/gradient_button.dart';
import '../../../../routes.dart';
import '../../../history/presentation/widgets/history_bottom_sheet.dart';
import '../../data/prediction_result_data.dart';
import '../../data/prediction_service.dart';
import '../widgets/property_specification_form.dart';
import 'cek_kewajaran_page.dart';

import 'result_page.dart';

/// Mode yang tersedia di tab Estimasi.
enum _EstimasiMode { prediksi, kewajaran }

/// Layar Estimasi (FR-MOB-02): Prediksi Harga Rumah dan Cek Kewajaran Harga.
/// Kedua mode memakai form spesifikasi properti yang sama persis
/// ([PropertySpecificationFormFields]).
class PredictFormPage extends StatefulWidget {
  const PredictFormPage({super.key});

  @override
  State<PredictFormPage> createState() => _PredictFormPageState();
}

class _PredictFormPageState extends State<PredictFormPage> {
  late final PropertySpecController _spec;

  _EstimasiMode _mode = _EstimasiMode.prediksi;
  bool _isLoading = false;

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
    final check = _spec.validate();
    if (check.error != null) {
      _showValidationError(check.error!);
      return;
    }
    final input = check.input!;

    setState(() => _isLoading = true);

    // Di lingkungan unit/widget test, gunakan jalur mock instan
    if (AuthSession.isTestMode) {
      _openResult(buildTestPrediction(input));
      return;
    }

    // Jalur produksi: Panggil REST API Flask POST /api/v1/predict
    PredictionResultData resultData;
    try {
      resultData = await PredictionService.predictPrice(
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
      return;
    } on ValidationFailure catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      _showValidationError(e.message);
      return;
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);

      showPredictionConnectionErrorDialog(
        context: context,
        errorMessage: e.toString(),
        onUseOffline: () {
          if (!mounted) return;
          _openResult(buildOfflinePrediction(input));
        },
      );
      return;
    }

    // Halaman bisa saja sudah ditutup saat request berjalan
    if (!mounted) return;
    _openResult(resultData);
  }

  /// Simpan ke riwayat lokal lalu buka halaman hasil.
  void _openResult(PredictionResultData data) {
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
    setState(() => _isLoading = false);
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => ResultPage(data: data, autoSaved: true)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isPrediksi = _mode == _EstimasiMode.prediksi;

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
            // Pemilih menu: Prediksi Harga / Cek Kewajaran
            SizedBox(
              width: double.infinity,
              child: SegmentedButton<_EstimasiMode>(
                showSelectedIcon: false,
                segments: const [
                  ButtonSegment(
                    value: _EstimasiMode.prediksi,
                    label: Text('Prediksi Harga'),
                  ),
                  ButtonSegment(
                    value: _EstimasiMode.kewajaran,
                    label: Text('Cek Kewajaran'),
                  ),
                ],
                selected: {_mode},
                onSelectionChanged: (selection) {
                  setState(() => _mode = selection.first);
                },
              ),
            ),
            const SizedBox(height: AppSizes.lg),

            // Header
            Text(
              isPrediksi ? 'Estimasi Biaya Properti' : 'Cek Kewajaran Harga',
              style: AppTypography.headlineBold,
            ),
            const SizedBox(height: AppSizes.xs),
            Text(
              isPrediksi
                  ? 'Masukkan spesifikasi properti untuk mendapatkan estimasi harga pasar dari model Machine Learning'
                  : 'Isi spesifikasi properti dan harga penawaran penjual untuk mengetahui apakah harganya Murah, Wajar, atau Mahal',
              style: AppTypography.bodySmall,
            ),
            const SizedBox(height: AppSizes.lg),

            // Form spesifikasi properti (dipakai bersama kedua menu)
            PropertySpecificationFormFields(controller: _spec),

            const SizedBox(height: AppSizes.lg),

            if (isPrediksi)
              GradientButton(
                text: _isLoading ? 'Menghitung Estimasi...' : 'Prediksi Harga',
                icon: _isLoading ? null : Icons.auto_awesome_rounded,
                onPressed: _isLoading ? null : _handlePredict,
              )
            else
              CekKewajaranSection(controller: _spec),

            const SizedBox(height: AppSizes.xxl),
          ],
        ),
      ),
    );
  }
}


/// Alias PredictFormScreen agar kompatibel dengan penamaan lama.
typedef PredictFormScreen = PredictFormPage;

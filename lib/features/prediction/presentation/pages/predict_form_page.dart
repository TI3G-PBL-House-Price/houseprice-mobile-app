import 'package:flutter/material.dart';

import '../../../../core/constants/app_sizes.dart';
import '../../../../core/constants/app_typography.dart';
import '../../../../core/failures.dart';
import '../../../../core/session/auth_session.dart';
import '../../../../core/theme/app_color_palette.dart';
import '../../../../core/widgets/gradient_button.dart';
import '../../../../core/widgets/house_price_app_bar.dart';
import '../../../../routes.dart';
import '../../../history/presentation/widgets/history_bottom_sheet.dart';
import '../../data/prediction_result_data.dart';
import '../../data/prediction_service.dart';
import '../widgets/property_specification_form.dart';
import 'result_page.dart';

/// Layar Estimasi Harga Rumah (FR-MOB-02) berbasis model Machine Learning.
class PredictFormPage extends StatefulWidget {
  const PredictFormPage({super.key});

  @override
  State<PredictFormPage> createState() => _PredictFormPageState();
}

class _PredictFormPageState extends State<PredictFormPage> {
  late final PropertySpecController _spec;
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
    final c = context.colors;
    ScaffoldMessenger.of(context).removeCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: c.danger,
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

    if (AuthSession.isTestMode) {
      _openResult(buildTestPrediction(input));
      return;
    }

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
      final c = context.colors;
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(context).removeCurrentSnackBar();
      ScaffoldMessenger.of(context).showSnackBar(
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
    final c = context.colors;

    return Scaffold(
      backgroundColor: c.canvas,
      appBar: const HousePriceAppBar(title: 'Estimasi Harga'),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSizes.base),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Estimasi Biaya Properti',
              style: AppTypography.headlineBold.copyWith(color: c.textPrimary),
            ),
            const SizedBox(height: AppSizes.xs),
            Text(
              'Masukkan spesifikasi properti untuk mendapatkan estimasi harga pasar dari model Machine Learning.',
              style: AppTypography.bodySmall.copyWith(color: c.textSecondary),
            ),
            const SizedBox(height: AppSizes.lg),
            PropertySpecificationFormFields(controller: _spec),
            const SizedBox(height: AppSizes.lg),
            GradientButton(
              semanticsId: 'predict_submit_button',
              text: _isLoading ? 'Menghitung Estimasi...' : 'Prediksi Harga',
              icon: _isLoading ? null : Icons.analytics_rounded,
              onPressed: _isLoading ? null : _handlePredict,
            ),
            const SizedBox(height: AppSizes.xxl),
          ],
        ),
      ),
    );
  }
}

/// Alias PredictFormScreen agar kompatibel dengan penamaan lama.
typedef PredictFormScreen = PredictFormPage;

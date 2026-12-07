import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:houseprice_mobile_app/core/session/auth_session.dart';
import 'package:houseprice_mobile_app/features/history/data/history_storage.dart';
import 'package:houseprice_mobile_app/features/history/presentation/widgets/history_bottom_sheet.dart';
import 'package:houseprice_mobile_app/features/kpr/presentation/pages/kpr_result_page.dart';
import 'package:houseprice_mobile_app/features/onboarding/presentation/pages/onboarding_page.dart';
import 'package:houseprice_mobile_app/features/prediction/presentation/pages/result_page.dart';
import 'package:houseprice_mobile_app/main.dart';
import 'package:houseprice_mobile_app/routes.dart';

void main() {
  group('Navigation Flow Tests (Splash -> Carousel -> Landing -> Login)', () {
    testWidgets('1. Splash Page renders logo, title, and loading indicator', (WidgetTester tester) async {
      SharedPreferences.setMockInitialValues({});
      AuthSession.isLoggedIn = false;
      AuthSession.token = null;

      await tester.pumpWidget(
        const HousePriceApp(initialRoute: AppRoutes.splash),
      );

      expect(find.text('HousePrice'), findsOneWidget);
      expect(find.text('Solusi Cerdas Valuasi Properti'), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);

      // Advance timer to trigger navigation to onboarding
      await tester.pump(const Duration(seconds: 3));
      await tester.pumpAndSettle();

      expect(find.text('Estimasi Harga Properti Akurat'), findsOneWidget);
    });

    testWidgets('2. Onboarding Carousel renders slides, Next, Skip, and Get Started buttons', (WidgetTester tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: OnboardingPage(),
        ),
      );

      // Verify first slide elements
      expect(find.text('Lewati'), findsOneWidget);
      expect(find.text('Estimasi Harga Properti Akurat'), findsOneWidget);
      expect(find.text('Lanjut'), findsOneWidget);

      // Tap Lanjut to go to slide 2
      await tester.tap(find.text('Lanjut'));
      await tester.pumpAndSettle();
      expect(find.text('Simulasi KPR Transparan'), findsOneWidget);

      // Tap Lanjut to go to slide 3
      await tester.tap(find.text('Lanjut'));
      await tester.pumpAndSettle();
      expect(find.text('Evaluasi Kewajaran Pasar'), findsOneWidget);
      expect(find.text('Mulai Sekarang'), findsOneWidget);
    });

    testWidgets('3. Landing Page can be accessed publicly without login and shows bottom menu bar', (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(
        const HousePriceApp(initialRoute: AppRoutes.landing),
      );
      await tester.pumpAndSettle();

      // Verify 5-tab bottom menu bar and tabs
      expect(find.byType(BottomNavigationBar), findsOneWidget);
      expect(find.text('Beranda'), findsOneWidget);
      expect(find.text('Estimasi'), findsOneWidget);
      expect(find.text('KPR'), findsOneWidget);
      expect(find.text('Notifikasi'), findsOneWidget);
      expect(find.text('Profil'), findsOneWidget);

      // Verify public information and quick access cards accessible without login
      expect(find.text('HousePrice'), findsOneWidget);
      expect(find.text('DKI Jakarta'), findsOneWidget);
      expect(find.text('Akses Cepat'), findsOneWidget);
      expect(find.text('Prediksi Harga'), findsOneWidget);
      expect(find.text('Cek Kewajaran'), findsOneWidget);
      expect(find.text('Statistik Wilayah'), findsOneWidget);
      expect(find.text('Rata-rata harga per kota administrasi'), findsOneWidget);
    });

    testWidgets('3b. Onboarding CTA routes guest directly to public MainNavigationPage', (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      SharedPreferences.setMockInitialValues({});
      AuthSession.isLoggedIn = false;
      AuthSession.token = null;

      await tester.pumpWidget(
        const HousePriceApp(initialRoute: AppRoutes.onboarding),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Lewati'));
      await tester.pumpAndSettle();

      expect(find.byType(BottomNavigationBar), findsOneWidget);
      expect(find.text('HousePrice'), findsOneWidget);
      expect(find.text('DKI Jakarta'), findsOneWidget);
    });

    testWidgets('4. Tapping Prediksi (Estimasi) on Landing Page redirects unauthenticated user to Login', (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      // Ensure user is not logged in
      AuthSession.isLoggedIn = false;

      await tester.pumpWidget(
        const HousePriceApp(initialRoute: AppRoutes.landing),
      );
      await tester.pumpAndSettle();

      // Tap Estimasi tab on BottomNavigationBar
      await tester.tap(find.text('Estimasi'));
      await tester.pumpAndSettle();

      // Should be redirected to Login page
      expect(find.text('Selamat Datang'), findsOneWidget);
      expect(find.text('Masuk ke Akun'), findsOneWidget);
    });

    testWidgets('5. Tapping KPR on Landing Page redirects unauthenticated user to Login', (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      // Ensure user is not logged in
      AuthSession.isLoggedIn = false;

      await tester.pumpWidget(
        const HousePriceApp(initialRoute: AppRoutes.landing),
      );
      await tester.pumpAndSettle();

      // Tap KPR tab on BottomNavigationBar
      await tester.tap(find.text('KPR'));
      await tester.pumpAndSettle();

      // Should be redirected to Login page
      expect(find.text('Selamat Datang'), findsOneWidget);
      expect(find.text('Masuk ke Akun'), findsOneWidget);
    });

    testWidgets('6. Direct access to protected route /predict-form redirects to Login via onGenerateRoute', (WidgetTester tester) async {
      AuthSession.isLoggedIn = false;

      await tester.pumpWidget(
        const HousePriceApp(initialRoute: AppRoutes.predictForm),
      );
      await tester.pumpAndSettle();

      // Should show Login page because unauthenticated
      expect(find.text('Selamat Datang'), findsOneWidget);
      expect(find.text('Masuk ke Akun'), findsOneWidget);
    });

    testWidgets('7. Tapping Riwayat when unauthenticated redirects to Login page', (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      AuthSession.isLoggedIn = false;

      await tester.pumpWidget(
        const HousePriceApp(initialRoute: AppRoutes.landing),
      );
      await tester.pumpAndSettle();

      // Tap Riwayat icon button on the AppBar
      await tester.tap(find.byTooltip('Riwayat'));
      await tester.pumpAndSettle();

      // Should redirect to Login page
      expect(find.text('Selamat Datang'), findsOneWidget);
      expect(find.text('Masuk ke Akun'), findsOneWidget);
    });

    testWidgets('8. History bottom sheet opens safely when user is authenticated with empty state', (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      SharedPreferences.setMockInitialValues({});
      AuthSession.currentUserId = 'user-test-8';
      AuthSession.currentUserEmail = 'user8@example.com';
      AuthSession.token = 'mock_token_8';
      AuthSession.isLoggedIn = true;
      await HistoryBottomSheet.resetHistory();

      await tester.pumpWidget(
        const HousePriceApp(initialRoute: AppRoutes.landing),
      );
      await tester.pumpAndSettle();

      // Tap Riwayat icon button on the AppBar
      await tester.tap(find.byTooltip('Riwayat'));
      await tester.pumpAndSettle();

      // Verify clean empty state (no hardcoded seed data)
      expect(find.text('Riwayat Kalkulasi'), findsOneWidget);
      expect(find.text('0 catatan tersimpan'), findsOneWidget);
      expect(find.text('Belum ada riwayat'), findsOneWidget);

      await HistoryBottomSheet.resetHistory();
    });

    testWidgets('9. ResultPage has only "Hitung Ulang" button (no "Simpan" and "Bagikan Estimasi Nilai")', (WidgetTester tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: ResultPage(),
        ),
      );
      await tester.pumpAndSettle();

      // Verify action buttons sesuai desain Figma
      expect(find.text('Hitung Ulang'), findsOneWidget);
      expect(find.text('Simpan'), findsNothing);
      expect(find.text('Bagikan Estimasi Nilai'), findsNothing);
    });

    testWidgets('10. KprResultPage has only "Hitung Ulang" button (no "Simpan Hasil Simulasi ke Riwayat")', (WidgetTester tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: KprResultPage(),
        ),
      );
      await tester.pumpAndSettle();

      // Verify 'Hitung Ulang' exists
      expect(find.text('Hitung Ulang'), findsOneWidget);

      // Verify 'Simpan Hasil Simulasi ke Riwayat' is removed
      expect(find.text('Simpan Hasil Simulasi ke Riwayat'), findsNothing);
    });

    testWidgets('11. Submitting Predict and KPR calculations adds isolated per-account records', (WidgetTester tester) async {
      SharedPreferences.setMockInitialValues({});
      AuthSession.currentUserId = 'user-test-11a';
      AuthSession.currentUserEmail = 'user11a@example.com';
      AuthSession.token = 'mock_token_11a';
      AuthSession.isLoggedIn = true;

      await HistoryBottomSheet.resetHistory();

      // Submit prediction with BE-04 specs
      await HistoryBottomSheet.addRecord(
        type: 'prediksi',
        location: 'Jakarta Barat - Kebon Jeruk',
        result: 3200000000,
        surfaceArea: 120,
        buildingArea: 90,
        bed: 3,
        bath: 2,
      );

      // Submit KPR
      await HistoryBottomSheet.addRecord(
        type: 'kpr',
        location: 'Simulasi KPR - 15 Tahun',
        result: 9500000,
      );

      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: HistoryBottomSheet(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Should have exactly 2 records for User A (no seed leakage)
      expect(find.text('2 catatan tersimpan'), findsOneWidget);
      expect(find.text('Jakarta Barat - Kebon Jeruk'), findsOneWidget);
      expect(find.text('Simulasi KPR - 15 Tahun'), findsOneWidget);

      // Switching to User B isolates records cleanly
      AuthSession.currentUserId = 'user-test-11b';
      AuthSession.currentUserEmail = 'user11b@example.com';
      await HistoryStorage.load();
      expect(HistoryStorage.records, isEmpty);

      // Restore & clean up User A for other tests
      AuthSession.currentUserId = 'user-test-11a';
      AuthSession.currentUserEmail = 'user11a@example.com';
      await HistoryBottomSheet.resetHistory();
    });
  });
}

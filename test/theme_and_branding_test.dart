import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:houseprice_mobile_app/core/session/auth_session.dart';
import 'package:houseprice_mobile_app/core/theme/app_color_palette.dart';
import 'package:houseprice_mobile_app/core/theme/theme_controller.dart';
import 'package:houseprice_mobile_app/core/widgets/house_price_app_bar.dart';
import 'package:houseprice_mobile_app/core/widgets/house_price_logo.dart';
import 'package:houseprice_mobile_app/main.dart';
import 'package:houseprice_mobile_app/routes.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    AuthSession.isLoggedIn = false;
    AuthSession.token = null;
    ThemeController.resetForTest();
  });

  tearDown(() {
    ThemeController.resetForTest();
  });

  group('ThemeController & Dark Mode Tests', () {
    test('ThemeController persists and restores ThemeMode', () async {
      await ThemeController.init();
      expect(ThemeController.themeMode.value, ThemeMode.system);

      await ThemeController.setThemeMode(ThemeMode.dark);
      expect(ThemeController.themeMode.value, ThemeMode.dark);

      // Re-init reads persisted dark mode
      ThemeController.resetForTest();
      await ThemeController.init();
      expect(ThemeController.themeMode.value, ThemeMode.dark);

      await ThemeController.setThemeMode(ThemeMode.light);
      expect(ThemeController.themeMode.value, ThemeMode.light);
    });

    testWidgets('HousePriceApp updates AppColorPalette when ThemeMode changes',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await ThemeController.setThemeMode(ThemeMode.light);
      await tester.pumpWidget(const HousePriceApp(initialRoute: AppRoutes.main));
      await tester.pumpAndSettle();

      var context = tester.element(find.text('Beranda'));
      expect(context.colors.isDark, isFalse);
      expect(context.colors.canvas, AppColorPalette.light.canvas);

      await ThemeController.setThemeMode(ThemeMode.dark);
      await tester.pumpAndSettle();

      context = tester.element(find.text('Beranda'));
      expect(context.colors.isDark, isTrue);
      expect(context.colors.canvas, AppColorPalette.dark.canvas);
    });
  });

  group('HousePriceLogo & HousePriceAppBar Tests', () {
    testWidgets('HousePriceLogo renders all variants cleanly',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: Row(
              children: [
                HousePriceLogo(size: 32, variant: HousePriceLogoVariant.badge),
                HousePriceLogo(
                  size: 32,
                  variant: HousePriceLogoVariant.markLight,
                ),
                HousePriceLogo(
                  size: 32,
                  variant: HousePriceLogoVariant.markDark,
                ),
              ],
            ),
          ),
        ),
      );

      expect(find.byType(HousePriceLogo), findsNWidgets(3));
    });

    testWidgets(
        'HousePriceAppBar shows Masuk for guest and Notifikasi icon when logged in',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            appBar: HousePriceAppBar(title: 'Estimasi Harga'),
          ),
        ),
      );

      expect(find.byType(HousePriceLogo), findsOneWidget);
      expect(find.text('Estimasi Harga'), findsOneWidget);
      expect(find.byTooltip('Riwayat'), findsOneWidget);
      expect(find.text('Masuk'), findsOneWidget);
      expect(find.byTooltip('Notifikasi'), findsNothing);

      AuthSession.isLoggedIn = true;
      AuthSession.loginState.value = true;
      await tester.pumpAndSettle();

      expect(find.text('Masuk'), findsNothing);
      expect(find.byTooltip('Notifikasi'), findsOneWidget);
    });

    testWidgets(
        'CekKewajaranPage hides back button by default (tab) and shows it when pushed',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            appBar: HousePriceAppBar(title: 'Cek Kewajaran'),
          ),
        ),
      );
      expect(find.byTooltip('Kembali'), findsNothing);

      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            appBar: HousePriceAppBar(
              title: 'Cek Kewajaran',
              showBackButton: true,
            ),
          ),
        ),
      );
      expect(find.byTooltip('Kembali'), findsOneWidget);
    });
  });
}

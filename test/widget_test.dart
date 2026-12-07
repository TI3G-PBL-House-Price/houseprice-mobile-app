import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:houseprice_mobile_app/main.dart';
import 'package:houseprice_mobile_app/routes.dart';

void main() {
  testWidgets('HousePrice app shows its 5-tab main navigation', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(const HousePriceApp(initialRoute: AppRoutes.main));
    await tester.pumpAndSettle();

    expect(find.byType(BottomNavigationBar), findsOneWidget);
    expect(find.text('Beranda'), findsOneWidget);
    expect(find.text('Estimasi'), findsOneWidget);
    expect(find.text('KPR'), findsOneWidget);
    expect(find.text('Notifikasi'), findsOneWidget);
    expect(find.text('Profil'), findsOneWidget);
  });
}

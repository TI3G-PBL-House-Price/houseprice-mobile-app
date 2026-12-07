import 'dart:async';

import 'package:flutter/material.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'core/constants/app_colors.dart';
import 'core/network/api_client.dart';
import 'core/notifications/push_notification_service.dart';
import 'core/session/auth_session.dart';
import 'core/theme/app_theme.dart';
import 'core/theme/theme_controller.dart';
import 'routes.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('id_ID', null);
  await ThemeController.init();
  await AuthSession.init();
  await PushNotificationService.init();
  HousePriceApp.registerUnauthorizedHandler();
  if (AuthSession.isLoggedIn) {
    unawaited(PushNotificationService.syncTokenWithBackend());
  }
  runApp(const HousePriceApp());
}

class HousePriceApp extends StatelessWidget {
  final String? initialRoute;

  const HousePriceApp({super.key, this.initialRoute});

  static final GlobalKey<NavigatorState> navigatorKey =
      GlobalKey<NavigatorState>();

  /// Mendaftarkan handler global untuk HTTP 401 (sesi kedaluwarsa/dicabut).
  static void registerUnauthorizedHandler() {
    ApiClient.onUnauthorized = () {
      if (AuthSession.isTestMode) return;

      final navContext = navigatorKey.currentContext;
      if (navContext != null) {
        ScaffoldMessenger.maybeOf(navContext)
          ?..removeCurrentSnackBar()
          ..showSnackBar(
            const SnackBar(
              content: Text(
                'Sesi Anda telah berakhir. Silakan masuk kembali.',
              ),
              backgroundColor: AppColors.primaryNavy,
              duration: Duration(seconds: 3),
            ),
          );
      }

      navigatorKey.currentState?.pushNamedAndRemoveUntil(
        AppRoutes.login,
        (route) => false,
      );
    };
  }

  @override
  Widget build(BuildContext context) {
    if (!AuthSession.isTestMode && ApiClient.onUnauthorized == null) {
      registerUnauthorizedHandler();
    }

    return ValueListenableBuilder<ThemeMode>(
      valueListenable: ThemeController.themeMode,
      builder: (context, mode, _) {
        return MaterialApp(
          navigatorKey: navigatorKey,
          title: 'HousePrice',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.lightTheme,
          darkTheme: AppTheme.darkTheme,
          themeMode: mode,
          initialRoute: initialRoute ?? AppRoutes.splash,
          routes: AppRoutes.routes,
          onGenerateRoute: AppRoutes.onGenerateRoute,
        );
      },
    );
  }
}

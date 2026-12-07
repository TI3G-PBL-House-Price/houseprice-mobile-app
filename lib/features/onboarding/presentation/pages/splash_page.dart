import 'dart:async';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../core/constants/app_sizes.dart';
import '../../../../core/constants/app_typography.dart';
import '../../../../core/session/auth_session.dart';
import '../../../../core/theme/app_color_palette.dart';
import '../../../../core/widgets/house_price_logo.dart';
import '../../../../routes.dart';

/// Layar Pembuka / Splash Screen.
/// Menampilkan logo HousePrice selama 3 detik,
/// kemudian memeriksa session dan status onboarding.
class SplashPage extends StatefulWidget {
  const SplashPage({super.key});

  @override
  State<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends State<SplashPage> {
  static const String _onboardingKey = 'has_seen_onboarding';

  Timer? _timer;
  bool _isNavigating = false;

  @override
  void initState() {
    super.initState();
    _startTimer();
  }

  void _startTimer() {
    _timer = Timer(const Duration(seconds: 3), () {
      _checkSessionAndNavigate();
    });
  }

  Future<void> _checkSessionAndNavigate() async {
    if (!mounted || _isNavigating) return;

    _isNavigating = true;

    String destination;

    try {
      await AuthSession.init();

      if (AuthSession.token != null &&
          AuthSession.token!.isNotEmpty &&
          AuthSession.isLoggedIn) {
        final isValid = await AuthSession.verifySession();

        if (isValid) {
          destination = AppRoutes.main;
        } else {
          final prefs = await SharedPreferences.getInstance();
          final hasSeenOnboarding = prefs.getBool(_onboardingKey) ?? false;
          destination =
              hasSeenOnboarding ? AppRoutes.main : AppRoutes.onboarding;
        }
      } else {
        final prefs = await SharedPreferences.getInstance();
        final hasSeenOnboarding = prefs.getBool(_onboardingKey) ?? false;
        destination = hasSeenOnboarding ? AppRoutes.main : AppRoutes.onboarding;
      }
    } catch (_) {
      destination = AppRoutes.main;
    }

    if (!mounted) return;
    Navigator.pushReplacementNamed(context, destination);
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Scaffold(
      backgroundColor: c.canvas,
      body: SafeArea(
        child: Stack(
          children: [
            Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const HousePriceLogo(size: 104),
                  const SizedBox(height: AppSizes.xl),
                  Text(
                    'HousePrice',
                    style: AppTypography.displayNominal.copyWith(
                      color: c.textPrimary,
                      fontSize: 28,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: AppSizes.xs),
                  Text(
                    'Solusi Cerdas Valuasi Properti',
                    style: AppTypography.bodyRegular.copyWith(
                      color: c.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: AppSizes.xxxl,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(
                    width: 24,
                    height: 24,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.5,
                      valueColor: AlwaysStoppedAnimation<Color>(c.accent),
                    ),
                  ),
                  const SizedBox(height: AppSizes.md),
                  Text(
                    'Memuat sistem...',
                    style: AppTypography.captionSmall.copyWith(
                      color: c.textHint,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/session/auth_session.dart';
import '../../../../routes.dart';
import '../../../home/presentation/pages/home_page.dart';
import '../../../kpr/presentation/pages/kpr_form_page.dart';
import '../../../notification/data/notification_service.dart';
import '../../../notification/presentation/pages/notification_page.dart';
import '../../../prediction/presentation/pages/predict_form_page.dart';
import '../../../profile/presentation/pages/profile_page.dart';

/// Scaffold pembungkus 5 tab BottomNavigationBar:
///   0. Beranda (Publik)
///   1. Estimasi (Perlu Login)
///   2. KPR (Perlu Login)
///   3. Notifikasi (Perlu Login + badge unread)
///   4. Profil (Publik -> guest prompt jika belum login)
class MainNavigationPage extends StatefulWidget {
  const MainNavigationPage({super.key});

  @override
  State<MainNavigationPage> createState() => _MainNavigationPageState();
}

class _MainNavigationPageState extends State<MainNavigationPage> {
  int _currentIndex = 0;

  late final List<Widget> _screens;

  @override
  void initState() {
    super.initState();
    _screens = [
      HomePage(onSelectTab: _onTabTapped),
      const PredictFormPage(),
      const KprFormPage(),
      const NotificationPage(),
      const ProfilePage(),
    ];

    AuthSession.loginState.addListener(_handleAuthStateChanged);

    if (AuthSession.isLoggedIn) {
      NotificationService.refreshUnreadCount();
    }
  }

  /// Sinkronkan tab aktif dan badge notifikasi saat status autentikasi berubah.
  void _handleAuthStateChanged() {
    if (!mounted) return;

    if (AuthSession.isLoggedIn) {
      NotificationService.refreshUnreadCount();
    } else {
      NotificationService.resetUnreadCount();
      if (_currentIndex == 1 || _currentIndex == 2 || _currentIndex == 3) {
        setState(() {
          _currentIndex = 0;
        });
      }
    }
  }

  @override
  void dispose() {
    AuthSession.loginState.removeListener(_handleAuthStateChanged);
    super.dispose();
  }

  void _onTabTapped(int index) {
    // Tab Estimasi (1), KPR (2), dan Notifikasi (3) memerlukan login.
    if ((index == 1 || index == 2 || index == 3) && !AuthSession.isLoggedIn) {
      final featureName = switch (index) {
        1 => 'Prediksi Harga Rumah',
        2 => 'Kalkulator KPR',
        3 => 'Notifikasi',
        _ => 'fitur ini',
      };

      ScaffoldMessenger.of(context).removeCurrentSnackBar();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Silakan masuk terlebih dahulu untuk mengakses fitur $featureName.',
          ),
          backgroundColor: AppColors.primaryNavy,
          duration: const Duration(seconds: 2),
        ),
      );

      Navigator.pushNamed(context, AppRoutes.login).then((_) {
        if (mounted && AuthSession.isLoggedIn) {
          setState(() => _currentIndex = index);
        }
      });

      return;
    }

    setState(() => _currentIndex = index);
  }

  Widget _buildNotificationIcon({required bool active}) {
    return ValueListenableBuilder<int>(
      valueListenable: NotificationService.unreadCountNotifier,
      builder: (context, unreadCount, _) {
        return Stack(
          clipBehavior: Clip.none,
          children: [
            Icon(
              active
                  ? Icons.notifications_rounded
                  : Icons.notifications_outlined,
            ),
            if (unreadCount > 0)
              Positioned(
                right: -6,
                top: -4,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 4,
                    vertical: 1,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.alertRed,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  constraints: const BoxConstraints(
                    minWidth: 16,
                    minHeight: 16,
                  ),
                  child: Text(
                    unreadCount > 99 ? '99+' : '$unreadCount',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: AppColors.white,
                      fontSize: 9,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(index: _currentIndex, children: _screens),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: AppColors.white,
          boxShadow: [
            BoxShadow(
              color: AppColors.primaryNavy.withValues(alpha: 0.08),
              blurRadius: 16,
              offset: const Offset(0, -4),
            ),
          ],
        ),
        child: BottomNavigationBar(
          type: BottomNavigationBarType.fixed,
          selectedFontSize: 11,
          unselectedFontSize: 11,
          currentIndex: _currentIndex,
          onTap: _onTabTapped,
          items: [
            const BottomNavigationBarItem(
              icon: Icon(Icons.home_outlined),
              activeIcon: Icon(Icons.home_rounded),
              label: 'Beranda',
            ),
            const BottomNavigationBarItem(
              icon: Icon(Icons.calculate_outlined),
              activeIcon: Icon(Icons.calculate_rounded),
              label: 'Estimasi',
            ),
            const BottomNavigationBarItem(
              icon: Icon(Icons.account_balance_outlined),
              activeIcon: Icon(Icons.account_balance_rounded),
              label: 'KPR',
            ),
            BottomNavigationBarItem(
              icon: _buildNotificationIcon(active: false),
              activeIcon: _buildNotificationIcon(active: true),
              label: 'Notifikasi',
            ),
            const BottomNavigationBarItem(
              icon: Icon(Icons.person_outline_rounded),
              activeIcon: Icon(Icons.person_rounded),
              label: 'Profil',
            ),
          ],
        ),
      ),
    );
  }
}

/// Alias MainNavigation agar kompatibel dengan penamaan lama.
typedef MainNavigation = MainNavigationPage;

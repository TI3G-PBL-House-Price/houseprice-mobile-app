import 'package:flutter/material.dart';

import '../../../../core/session/auth_session.dart';
import '../../../../core/theme/app_color_palette.dart';
import '../../../../routes.dart';
import '../../../home/presentation/pages/home_page.dart';
import '../../../kpr/presentation/pages/kpr_form_page.dart';
import '../../../notification/data/notification_service.dart';
import '../../../prediction/presentation/pages/cek_kewajaran_page.dart';
import '../../../prediction/presentation/pages/predict_form_page.dart';
import '../../../profile/presentation/pages/profile_page.dart';

/// Scaffold pembungkus 5 tab BottomNavigationBar:
///   0. Beranda (Publik)
///   1. Estimasi (Perlu Login)
///   2. Kewajaran (Perlu Login)
///   3. KPR (Perlu Login)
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
      const CekKewajaranPage(),
      const KprFormPage(),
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
    // Tab Estimasi (1), Kewajaran (2), dan KPR (3) memerlukan login.
    if ((index == 1 || index == 2 || index == 3) && !AuthSession.isLoggedIn) {
      final featureName = switch (index) {
        1 => 'Prediksi Harga Rumah',
        2 => 'Cek Kewajaran Harga',
        3 => 'Kalkulator KPR',
        _ => 'fitur ini',
      };

      ScaffoldMessenger.of(context).removeCurrentSnackBar();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Silakan masuk terlebih dahulu untuk mengakses fitur $featureName.',
          ),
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

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Scaffold(
      body: IndexedStack(index: _currentIndex, children: _screens),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: c.surface,
          border: Border(top: BorderSide(color: c.border, width: 1)),
        ),
        child: BottomNavigationBar(
          type: BottomNavigationBarType.fixed,
          backgroundColor: c.surface,
          elevation: 0,
          selectedFontSize: 11,
          unselectedFontSize: 11,
          currentIndex: _currentIndex,
          onTap: _onTabTapped,
          items: const [
            BottomNavigationBarItem(
              icon: Icon(Icons.home_outlined),
              activeIcon: Icon(Icons.home_rounded),
              label: 'Beranda',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.analytics_outlined),
              activeIcon: Icon(Icons.analytics_rounded),
              label: 'Estimasi',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.price_check_outlined),
              activeIcon: Icon(Icons.price_check_rounded),
              label: 'Kewajaran',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.account_balance_outlined),
              activeIcon: Icon(Icons.account_balance_rounded),
              label: 'KPR',
            ),
            BottomNavigationBarItem(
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

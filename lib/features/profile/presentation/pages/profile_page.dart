import 'package:flutter/material.dart';

import '../../../../core/constants/app_sizes.dart';
import '../../../../core/constants/app_typography.dart';
import '../../../../core/session/auth_session.dart';
import '../../../../core/theme/app_color_palette.dart';
import '../../../../core/theme/theme_controller.dart';
import '../../../../core/widgets/gradient_button.dart';
import '../../../../core/widgets/house_price_app_bar.dart';
import '../../../../routes.dart';
import '../../../history/data/history_storage.dart';
import '../../../history/presentation/widgets/history_bottom_sheet.dart';
import '../../data/profile_service.dart';
import '../../domain/user_profile.dart';
import '../widgets/edit_profile_dialog.dart';

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  Future<UserProfile>? _profileFuture;
  bool _isLoggingOut = false;

  @override
  void initState() {
    super.initState();
    AuthSession.loginState.addListener(_handleAuthChanged);
    if (AuthSession.isLoggedIn) {
      _loadProfile();
    }
  }

  void _handleAuthChanged() {
    if (!mounted) return;
    setState(() {
      if (AuthSession.isLoggedIn) {
        _loadProfile();
      } else {
        _profileFuture = null;
      }
    });
  }

  void _loadProfile() {
    _profileFuture = ProfileService.getProfile();
  }

  @override
  void dispose() {
    AuthSession.loginState.removeListener(_handleAuthChanged);
    super.dispose();
  }

  Future<void> _refreshProfile() async {
    setState(_loadProfile);
    try {
      await _profileFuture;
    } catch (_) {}
  }

  Future<void> _openEditDialog(UserProfile profile) async {
    final result = await showDialog<ProfileUpdateResult>(
      context: context,
      builder: (context) => EditProfileDialog(profile: profile),
    );

    if (!mounted || result == null) return;

    if (result.passwordChanged) {
      await AuthSession.clearLocalSession();
      if (!mounted) return;

      ScaffoldMessenger.of(context)
        ..removeCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text(
              'Kata sandi berhasil diubah. Silakan masuk kembali dengan kata sandi baru.',
            ),
            duration: Duration(seconds: 3),
          ),
        );

      Navigator.pushNamedAndRemoveUntil(
        context,
        AppRoutes.login,
        (route) => false,
      );
      return;
    }

    setState(() {
      _profileFuture = Future.value(result.profile);
    });

    ScaffoldMessenger.of(context)
      ..removeCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(
          content: Text('Profil berhasil diperbarui.'),
          duration: Duration(seconds: 2),
        ),
      );
  }

  Future<void> _confirmLogout() async {
    final c = context.colors;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Keluar dari Akun?'),
          content: const Text(
            'Apakah Anda yakin ingin keluar dari akun ini?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Batal'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              style: ElevatedButton.styleFrom(
                backgroundColor: c.danger,
                foregroundColor: Colors.white,
              ),
              child: const Text('Keluar'),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !mounted || _isLoggingOut) return;

    setState(() => _isLoggingOut = true);

    try {
      await AuthSession.logout();
      HistoryStorage.clearMemory();

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Berhasil keluar dari akun.'),
        ),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Terjadi kesalahan saat keluar dari akun.'),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isLoggingOut = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    if (!AuthSession.isLoggedIn) {
      return _buildGuestPage(c);
    }

    return Scaffold(
      backgroundColor: c.canvas,
      appBar: const HousePriceAppBar(title: 'Profil'),
      body: FutureBuilder<UserProfile>(
        future: _profileFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError || !snapshot.hasData) {
            return _buildErrorState(c);
          }

          return RefreshIndicator(
            onRefresh: _refreshProfile,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(AppSizes.base),
              children: [
                _buildProfileCard(c, snapshot.data!),
                const SizedBox(height: AppSizes.base),
                _buildThemeSelectorCard(c),
                const SizedBox(height: AppSizes.base),
                _buildHistoryTile(c),
                const SizedBox(height: AppSizes.xl),
                _buildLogoutButton(c),
                const SizedBox(height: AppSizes.xxl),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildGuestPage(AppColorPalette c) {
    return Scaffold(
      backgroundColor: c.canvas,
      appBar: const HousePriceAppBar(title: 'Profil'),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSizes.base),
        child: Column(
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(AppSizes.xl),
              decoration: BoxDecoration(
                color: c.surface,
                borderRadius: BorderRadius.circular(AppSizes.radiusLg),
                border: Border.all(color: c.border),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding: const EdgeInsets.all(AppSizes.base),
                    decoration: BoxDecoration(
                      color: c.accentBg,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.account_circle_outlined,
                      size: 56,
                      color: c.accent,
                    ),
                  ),
                  const SizedBox(height: AppSizes.md),
                  Text(
                    'Masuk ke Akun Anda',
                    style: AppTypography.sectionHeader.copyWith(
                      color: c.textPrimary,
                    ),
                  ),
                  const SizedBox(height: AppSizes.sm),
                  Text(
                    'Masuk atau daftar untuk mengelola profil, menyimpan riwayat kalkulasi, dan menerima notifikasi pasar.',
                    textAlign: TextAlign.center,
                    style: AppTypography.bodySmall.copyWith(
                      color: c.textSecondary,
                    ),
                  ),
                  const SizedBox(height: AppSizes.lg),
                  GradientButton(
                    text: 'Masuk',
                    icon: Icons.login_rounded,
                    onPressed: () {
                      Navigator.pushNamed(context, AppRoutes.login);
                    },
                  ),
                  const SizedBox(height: AppSizes.sm),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton(
                      onPressed: () {
                        Navigator.pushNamed(context, AppRoutes.register);
                      },
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(
                          vertical: AppSizes.md,
                        ),
                        side: BorderSide(color: c.borderStrong),
                      ),
                      child: const Text('Daftar Akun'),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSizes.base),
            _buildThemeSelectorCard(c),
            const SizedBox(height: AppSizes.xxl),
          ],
        ),
      ),
    );
  }

  Widget _buildThemeSelectorCard(AppColorPalette c) {
    return Container(
      padding: const EdgeInsets.all(AppSizes.base),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(AppSizes.radiusLg),
        border: Border.all(color: c.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(AppSizes.sm),
                decoration: BoxDecoration(
                  color: c.accentBg,
                  borderRadius: BorderRadius.circular(AppSizes.radiusSm),
                ),
                child: Icon(
                  Icons.palette_outlined,
                  size: AppSizes.iconMd,
                  color: c.accent,
                ),
              ),
              const SizedBox(width: AppSizes.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Tampilan Aplikasi',
                      style: AppTypography.sectionHeader.copyWith(
                        color: c.textPrimary,
                      ),
                    ),
                    Text(
                      'Pilih mode terang atau gelap sesuai kenyamanan',
                      style: AppTypography.captionSmall.copyWith(
                        color: c.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSizes.md),
          ValueListenableBuilder<ThemeMode>(
            valueListenable: ThemeController.themeMode,
            builder: (context, currentMode, _) {
              return Container(
                padding: const EdgeInsets.all(AppSizes.xs),
                decoration: BoxDecoration(
                  color: c.surfaceMuted,
                  borderRadius: BorderRadius.circular(AppSizes.radiusMd),
                  border: Border.all(color: c.border),
                ),
                child: Row(
                  children: [
                    _buildThemeOption(
                      c: c,
                      mode: ThemeMode.system,
                      currentMode: currentMode,
                      label: 'Sistem',
                      icon: Icons.brightness_auto_rounded,
                    ),
                    _buildThemeOption(
                      c: c,
                      mode: ThemeMode.light,
                      currentMode: currentMode,
                      label: 'Terang',
                      icon: Icons.light_mode_rounded,
                    ),
                    _buildThemeOption(
                      c: c,
                      mode: ThemeMode.dark,
                      currentMode: currentMode,
                      label: 'Gelap',
                      icon: Icons.dark_mode_rounded,
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildThemeOption({
    required AppColorPalette c,
    required ThemeMode mode,
    required ThemeMode currentMode,
    required String label,
    required IconData icon,
  }) {
    final isSelected = currentMode == mode;

    return Expanded(
      child: GestureDetector(
        onTap: () => ThemeController.setThemeMode(mode),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: isSelected ? c.surface : Colors.transparent,
            borderRadius: BorderRadius.circular(AppSizes.radiusSm),
            border: isSelected
                ? Border.all(color: c.accent.withValues(alpha: 0.45))
                : null,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 16,
                color: isSelected ? c.accent : c.textSecondary,
              ),
              const SizedBox(width: 6),
              Text(
                label,
                style: AppTypography.caption.copyWith(
                  color: isSelected ? c.accent : c.textSecondary,
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildProfileCard(AppColorPalette c, UserProfile profile) {
    final statusColor = profile.isActive ? c.success : c.danger;
    final statusBackground = profile.isActive ? c.successBg : c.dangerBg;

    return Container(
      padding: const EdgeInsets.all(AppSizes.lg),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(AppSizes.radiusLg),
        border: Border.all(color: c.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              padding: const EdgeInsets.all(AppSizes.lg),
              decoration: BoxDecoration(
                color: c.accentBg,
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.person_rounded,
                size: 42,
                color: c.accent,
              ),
            ),
          ),
          const SizedBox(height: AppSizes.md),
          Center(
            child: Text(
              profile.fullName,
              style: AppTypography.sectionHeader.copyWith(color: c.textPrimary),
              textAlign: TextAlign.center,
            ),
          ),
          const SizedBox(height: AppSizes.xs),
          Center(
            child: Container(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSizes.md,
                vertical: AppSizes.xs,
              ),
              decoration: BoxDecoration(
                color: statusBackground,
                borderRadius: BorderRadius.circular(AppSizes.radiusSm),
                border: Border.all(color: statusColor.withValues(alpha: 0.25)),
              ),
              child: Text(
                profile.isActive ? 'Akun Aktif' : 'Akun Tidak Aktif',
                style: AppTypography.caption.copyWith(
                  color: statusColor,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
          const SizedBox(height: AppSizes.lg),
          Divider(color: c.border),
          const SizedBox(height: AppSizes.xs),
          _buildInfoRow(
            c: c,
            icon: Icons.person_outline_rounded,
            label: 'Nama Lengkap',
            value: profile.fullName,
          ),
          _buildInfoRow(
            c: c,
            icon: Icons.email_outlined,
            label: 'Email',
            value: profile.email,
          ),
          _buildInfoRow(
            c: c,
            icon: Icons.phone_outlined,
            label: 'Nomor HP',
            value: profile.phoneNumber?.isNotEmpty == true
                ? profile.phoneNumber!
                : 'Belum ditambahkan',
          ),
          const SizedBox(height: AppSizes.md),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: () => _openEditDialog(profile),
              icon: Icon(Icons.edit_outlined, size: 18, color: c.accent),
              label: Text(
                'Edit Profil',
                style: AppTypography.caption.copyWith(
                  color: c.accent,
                  fontWeight: FontWeight.w700,
                ),
              ),
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: AppSizes.md),
                side: BorderSide(color: c.accent.withValues(alpha: 0.35)),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoRow({
    required AppColorPalette c,
    required IconData icon,
    required String label,
    required String value,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSizes.sm),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            icon,
            color: c.textSecondary,
            size: 21,
          ),
          const SizedBox(width: AppSizes.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: AppTypography.caption.copyWith(color: c.textHint),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: AppTypography.inputContent.copyWith(
                    color: c.textPrimary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHistoryTile(AppColorPalette c) {
    return Material(
      color: c.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppSizes.radiusLg),
        side: BorderSide(color: c.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        leading: Container(
          padding: const EdgeInsets.all(AppSizes.sm),
          decoration: BoxDecoration(
            color: c.accentBg,
            borderRadius: BorderRadius.circular(AppSizes.radiusSm),
          ),
          child: Icon(
            Icons.history_rounded,
            color: c.accent,
            size: AppSizes.iconMd,
          ),
        ),
        title: Text(
          'Riwayat Kalkulasi',
          style: AppTypography.inputContent.copyWith(color: c.textPrimary),
        ),
        subtitle: Text(
          'Lihat riwayat perhitungan properti Anda',
          style: AppTypography.bodySmall.copyWith(color: c.textSecondary),
        ),
        trailing: Icon(Icons.chevron_right_rounded, color: c.textHint),
        onTap: () => HistoryBottomSheet.show(context),
      ),
    );
  }

  Widget _buildLogoutButton(AppColorPalette c) {
    return SizedBox(
      width: double.infinity,
      child: OutlinedButton.icon(
        onPressed: _isLoggingOut ? null : _confirmLogout,
        icon: _isLoggingOut
            ? const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : Icon(Icons.logout_rounded, color: c.danger),
        label: Text(_isLoggingOut ? 'Keluar...' : 'Keluar dari Akun'),
        style: OutlinedButton.styleFrom(
          foregroundColor: c.danger,
          side: BorderSide(color: c.danger),
          padding: const EdgeInsets.symmetric(vertical: AppSizes.md),
        ),
      ),
    );
  }

  Widget _buildErrorState(AppColorPalette c) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSizes.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.cloud_off_rounded,
              size: 52,
              color: c.textSecondary,
            ),
            const SizedBox(height: AppSizes.md),
            Text(
              'Gagal memuat profil',
              style: AppTypography.sectionHeader.copyWith(color: c.textPrimary),
            ),
            const SizedBox(height: AppSizes.sm),
            Text(
              'Periksa koneksi internet Anda, lalu coba lagi.',
              textAlign: TextAlign.center,
              style: AppTypography.bodySmall.copyWith(color: c.textSecondary),
            ),
            const SizedBox(height: AppSizes.md),
            ElevatedButton.icon(
              onPressed: _refreshProfile,
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Coba Lagi'),
            ),
          ],
        ),
      ),
    );
  }
}

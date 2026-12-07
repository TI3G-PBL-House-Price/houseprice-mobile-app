
import 'package:flutter/material.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_sizes.dart';
import '../../../../core/constants/app_typography.dart';
import '../../../../core/session/auth_session.dart';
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
    } catch (_) {
      // Error ditampilkan melalui FutureBuilder.
    }
  }

  Future<void> _openEditDialog(UserProfile profile) async {
    final result = await showDialog<ProfileUpdateResult>(
      context: context,
      builder: (context) {
        return EditProfileDialog(profile: profile);
      },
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
            backgroundColor: AppColors.primaryNavy,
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
          backgroundColor: AppColors.primaryNavy,
          duration: Duration(seconds: 2),
        ),
      );
  }

  Future<void> _showEditDialogFromAppBar() async {
    final profileFuture = _profileFuture;

    if (profileFuture == null) return;

    try {
      final profile = await profileFuture;

      if (!mounted || !AuthSession.isLoggedIn) return;

      await _openEditDialog(profile);
    } catch (_) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Profil belum berhasil dimuat. Coba lagi.'),
        ),
      );
    }
  }

  Future<void> _confirmLogout() async {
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
              onPressed: () {
                Navigator.pop(dialogContext, false);
              },
              child: const Text('Batal'),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(dialogContext, true);
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.alertRed,
                foregroundColor: Colors.white,
              ),
              child: const Text('Keluar'),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !mounted || _isLoggingOut) return;

    setState(() {
      _isLoggingOut = true;
    });

    try {
      await AuthSession.logout();

      // Bersihkan cache memori tanpa menghapus riwayat permanen akun.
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
        setState(() {
          _isLoggingOut = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!AuthSession.isLoggedIn) {
      return _buildGuestPage();
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(
          'Profil Pengguna',
          style: AppTypography.sectionHeader,
        ),
        backgroundColor: AppColors.background,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(
              Icons.edit_outlined,
              color: AppColors.primaryBlue,
            ),
            tooltip: 'Edit Profil',
            onPressed: _showEditDialogFromAppBar,
          ),
        ],
      ),
      body: FutureBuilder<UserProfile>(
        future: _profileFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }

          if (snapshot.hasError || !snapshot.hasData) {
            return _buildErrorState();
          }

          return RefreshIndicator(
            onRefresh: _refreshProfile,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(AppSizes.base),
              children: [
                _buildProfileCard(snapshot.data!),
                const SizedBox(height: AppSizes.lg),
                _buildHistoryTile(),
                const SizedBox(height: AppSizes.xxl),
                _buildLogoutButton(),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildGuestPage() {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(
          'Profil Pengguna',
          style: AppTypography.sectionHeader,
        ),
        backgroundColor: AppColors.background,
        elevation: 0,
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(AppSizes.xl),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.account_circle_outlined,
                size: 76,
                color: AppColors.primaryBlue,
              ),
              const SizedBox(height: AppSizes.md),
              Text(
                'Masuk ke Akun Anda',
                style: AppTypography.sectionHeader,
              ),
              const SizedBox(height: AppSizes.sm),
              Text(
                'Masuk atau daftar untuk melihat dan mengelola profil Anda.',
                textAlign: TextAlign.center,
                style: AppTypography.bodySmall,
              ),
              const SizedBox(height: AppSizes.lg),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.pushNamed(context, AppRoutes.login);
                  },
                  child: const Text('Masuk'),
                ),
              ),
              TextButton(
                onPressed: () {
                  Navigator.pushNamed(context, AppRoutes.register);
                },
                child: const Text('Daftar Akun'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildProfileCard(UserProfile profile) {
    final statusColor = profile.isActive
        ? AppColors.successGreen
        : AppColors.alertRed;

    final statusBackground = profile.isActive
        ? AppColors.successGreenBg
        : AppColors.alertRedBg;

    return Container(
      padding: const EdgeInsets.all(AppSizes.lg),
      decoration: BoxDecoration(
        color: AppColors.cardBackground,
        borderRadius: BorderRadius.circular(AppSizes.radiusLg),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              padding: const EdgeInsets.all(AppSizes.lg),
              decoration: const BoxDecoration(
                color: AppColors.infoBlueBg,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.person_rounded,
                size: 42,
                color: AppColors.primaryBlue,
              ),
            ),
          ),
          const SizedBox(height: AppSizes.md),
          Center(
            child: Text(
              profile.fullName,
              style: AppTypography.sectionHeader,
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
          const Divider(),
          _buildInfoRow(
            icon: Icons.person_outline,
            label: 'Nama Lengkap',
            value: profile.fullName,
          ),
          _buildInfoRow(
            icon: Icons.email_outlined,
            label: 'Email',
            value: profile.email,
          ),
          _buildInfoRow(
            icon: Icons.phone_outlined,
            label: 'Nomor HP',
            value: profile.phoneNumber?.isNotEmpty == true
                ? profile.phoneNumber!
                : 'Belum ditambahkan',
          ),
        ],
      ),
    );
  }

  Widget _buildInfoRow({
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
            color: AppColors.textSecondary,
            size: 21,
          ),
          const SizedBox(width: AppSizes.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: AppTypography.caption),
                const SizedBox(height: 2),
                Text(value, style: AppTypography.inputContent),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHistoryTile() {
    return Card(
      color: AppColors.cardBackground,
      elevation: 0,
      child: ListTile(
        leading: const Icon(
          Icons.history_rounded,
          color: AppColors.primaryBlue,
        ),
        title: Text(
          'Riwayat Kalkulasi',
          style: AppTypography.inputContent,
        ),
        subtitle: Text(
          'Lihat riwayat perhitungan properti Anda',
          style: AppTypography.bodySmall,
        ),
        trailing: const Icon(Icons.chevron_right_rounded),
        onTap: () {
          HistoryBottomSheet.show(context);
        },
      ),
    );
  }

  Widget _buildLogoutButton() {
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
            : const Icon(Icons.logout_rounded),
        label: Text(_isLoggingOut ? 'Keluar...' : 'Keluar dari Akun'),
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.alertRed,
          side: const BorderSide(color: AppColors.alertRed),
          padding: const EdgeInsets.symmetric(vertical: AppSizes.md),
        ),
      ),
    );
  }

  Widget _buildErrorState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSizes.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.cloud_off_rounded,
              size: 52,
              color: AppColors.textSecondary,
            ),
            const SizedBox(height: AppSizes.md),
            Text(
              'Gagal memuat profil',
              style: AppTypography.sectionHeader,
            ),
            const SizedBox(height: AppSizes.sm),
            Text(
              'Periksa koneksi internet Anda, lalu coba lagi.',
              textAlign: TextAlign.center,
              style: AppTypography.bodySmall,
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

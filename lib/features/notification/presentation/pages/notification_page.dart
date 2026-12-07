
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_sizes.dart';
import '../../../../core/constants/app_typography.dart';
import '../../../../core/session/auth_session.dart';
import '../../../../core/widgets/gradient_button.dart';
import '../../../../routes.dart';
import '../../data/notification_service.dart';
import '../../domain/notification_model.dart';

class NotificationPage extends StatefulWidget {
  const NotificationPage({super.key});

  @override
  State<NotificationPage> createState() => _NotificationPageState();
}

class _NotificationPageState extends State<NotificationPage> {
  List<AppNotification> _notifications = [];
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    AuthSession.loginState.addListener(_handleAuthChanged);
    _loadNotifications();
  }

  @override
  void dispose() {
    AuthSession.loginState.removeListener(_handleAuthChanged);
    super.dispose();
  }

  void _handleAuthChanged() {
    if (!mounted) return;

    if (AuthSession.isLoggedIn) {
      _loadNotifications();
    } else {
      NotificationService.resetUnreadCount();
      setState(() {
        _notifications = [];
        _isLoading = false;
      });
    }
  }

  Future<void> _loadNotifications() async {
    if (!AuthSession.isLoggedIn ||
        AuthSession.isTestMode ||
        AuthSession.token == null ||
        AuthSession.token!.startsWith('mock_')) {
      if (mounted) {
        setState(() {
          _notifications = [];
          _isLoading = false;
        });
      }
      return;
    }

    if (mounted) {
      setState(() => _isLoading = true);
    }

    try {
      final result = await NotificationService.getNotifications();

      if (!mounted) return;

      NotificationService.unreadCountNotifier.value = result.unreadCount;

      setState(() {
        _notifications = result.notifications;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() => _isLoading = false);

      ScaffoldMessenger.of(context)
        ..removeCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text('Gagal memuat notifikasi: $e'),
          ),
        );
    }
  }

  Future<void> _markAsRead(AppNotification notification) async {
    try {
      await NotificationService.markAsRead(
        notificationId: notification.id,
      );

      if (!mounted) return;

      final updated = _notifications
          .map(
            (item) => item.id == notification.id
                ? item.copyWith(isRead: true)
                : item,
          )
          .toList();

      final unreadCount = updated.where((item) => !item.isRead).length;
      NotificationService.unreadCountNotifier.value = unreadCount;

      setState(() {
        _notifications = updated;
      });

      await _loadNotifications();
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context)
        ..removeCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text('Gagal memperbarui notifikasi: $e'),
          ),
        );
    }
  }

  Future<void> _markAllAsRead() async {
    try {
      await NotificationService.markAllAsRead();

      if (!mounted) return;

      NotificationService.unreadCountNotifier.value = 0;

      setState(() {
        _notifications = _notifications
            .map((item) => item.copyWith(isRead: true))
            .toList();
      });

      await _loadNotifications();
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context)
        ..removeCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text('Gagal memperbarui notifikasi: $e'),
          ),
        );
    }
  }

  String _formatDate(DateTime date) {
    try {
      return DateFormat('dd MMM yyyy, HH:mm', 'id_ID').format(date);
    } catch (_) {
      const months = [
        'Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun',
        'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des',
      ];
      final month = months[date.month - 1];
      final hour = date.hour.toString().padLeft(2, '0');
      final minute = date.minute.toString().padLeft(2, '0');
      return '${date.day} $month ${date.year}, $hour:$minute';
    }
  }

  ({IconData icon, Color fg, Color bg, String label}) _styleForType(
    String type,
  ) {
    switch (type.toUpperCase()) {
      case 'MARKET_UPDATE':
        return (
          icon: Icons.trending_up_rounded,
          fg: AppColors.successGreen,
          bg: AppColors.successGreenBg,
          label: 'Pasar',
        );
      case 'PREDICTION':
        return (
          icon: Icons.auto_awesome_rounded,
          fg: AppColors.primaryBlue,
          bg: AppColors.infoBlueBg,
          label: 'Prediksi',
        );
      default:
        return (
          icon: Icons.campaign_rounded,
          fg: AppColors.primaryNavy,
          bg: AppColors.inputSurface,
          label: 'Sistem',
        );
    }
  }

  Widget _buildGuestState() {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text('Notifikasi', style: AppTypography.sectionHeader),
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
                Icons.notifications_paused_outlined,
                size: 72,
                color: AppColors.textHint,
              ),
              const SizedBox(height: AppSizes.base),
              Text(
                'Masuk untuk Melihat Notifikasi',
                style: AppTypography.sectionHeader,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppSizes.sm),
              Text(
                'Dapatkan pembaruan perkembangan pasar properti, hasil prediksi pertama, dan pengumuman sistem.',
                style: AppTypography.bodySmall.copyWith(
                  color: AppColors.textSecondary,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppSizes.xl),
              GradientButton(
                text: 'Masuk Sekarang',
                icon: Icons.login_rounded,
                onPressed: () {
                  Navigator.pushNamed(context, AppRoutes.login).then((_) {
                    if (mounted && AuthSession.isLoggedIn) {
                      _loadNotifications();
                    }
                  });
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: AuthSession.loginState,
      builder: (context, isLoggedIn, _) {
        if (!isLoggedIn) {
          return _buildGuestState();
        }

        final unreadCount =
            _notifications.where((item) => !item.isRead).length;

        return Scaffold(
          backgroundColor: AppColors.background,
          appBar: AppBar(
            title: Text('Notifikasi', style: AppTypography.sectionHeader),
            backgroundColor: AppColors.background,
            elevation: 0,
            actions: [
              if (unreadCount > 0)
                IconButton(
                  tooltip: 'Tandai semua dibaca',
                  onPressed: _markAllAsRead,
                  icon: const Icon(Icons.done_all_rounded),
                ),
            ],
          ),
          body: _isLoading
              ? const Center(child: CircularProgressIndicator())
              : _notifications.isEmpty
                  ? RefreshIndicator(
                      onRefresh: _loadNotifications,
                      child: ListView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        children: const [
                          SizedBox(height: 140),
                          Icon(
                            Icons.notifications_none_rounded,
                            size: 64,
                            color: Colors.grey,
                          ),
                          SizedBox(height: 12),
                          Center(
                            child: Text(
                              'Belum ada notifikasi',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          SizedBox(height: 4),
                          Center(
                            child: Text(
                              'Notifikasi terbaru akan muncul di sini.',
                              style: TextStyle(color: Colors.grey),
                            ),
                          ),
                        ],
                      ),
                    )
                  : RefreshIndicator(
                      onRefresh: _loadNotifications,
                      child: ListView.separated(
                        padding: const EdgeInsets.all(16),
                        itemCount: _notifications.length,
                        separatorBuilder: (_, _) =>
                            const SizedBox(height: 10),
                        itemBuilder: (context, index) {
                          final notification = _notifications[index];
                          final badge = _styleForType(notification.type);

                          return Card(
                            elevation: 0,
                            color: notification.isRead
                                ? AppColors.white
                                : AppColors.infoBlueBg,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(
                                AppSizes.radiusMd,
                              ),
                            ),
                            child: ListTile(
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 10,
                              ),
                              leading: CircleAvatar(
                                backgroundColor: badge.bg,
                                child: Icon(badge.icon, color: badge.fg),
                              ),
                              title: Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      notification.title,
                                      style: TextStyle(
                                        fontWeight: notification.isRead
                                            ? FontWeight.w600
                                            : FontWeight.bold,
                                        color: AppColors.textPrimary,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 6,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: badge.bg,
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                    child: Text(
                                      badge.label,
                                      style: TextStyle(
                                        fontSize: 10,
                                        fontWeight: FontWeight.w600,
                                        color: badge.fg,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              subtitle: Padding(
                                padding: const EdgeInsets.only(top: 6),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      notification.message,
                                      style: const TextStyle(
                                        color: AppColors.textSecondary,
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      _formatDate(notification.createdAt),
                                      style: const TextStyle(
                                        fontSize: 11,
                                        color: AppColors.textHint,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              trailing: notification.isRead
                                  ? null
                                  : const Icon(
                                      Icons.circle,
                                      size: 10,
                                      color: AppColors.primaryBlue,
                                    ),
                              onTap: () {
                                if (!notification.isRead) {
                                  _markAsRead(notification);
                                }
                              },
                            ),
                          );
                        },
                      ),
                    ),
        );
      },
    );
  }
}

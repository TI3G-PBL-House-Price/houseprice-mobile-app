import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../core/constants/app_sizes.dart';
import '../../../../core/constants/app_typography.dart';
import '../../../../core/session/auth_session.dart';
import '../../../../core/theme/app_color_palette.dart';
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
          SnackBar(content: Text('Gagal memuat notifikasi: $e')),
        );
    }
  }

  Future<void> _markAsRead(AppNotification notification) async {
    try {
      await NotificationService.markAsRead(notificationId: notification.id);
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
          SnackBar(content: Text('Gagal memperbarui notifikasi: $e')),
        );
    }
  }

  Future<void> _markAllAsRead() async {
    try {
      await NotificationService.markAllAsRead();
      if (!mounted) return;

      NotificationService.unreadCountNotifier.value = 0;

      setState(() {
        _notifications =
            _notifications.map((item) => item.copyWith(isRead: true)).toList();
      });

      await _loadNotifications();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..removeCurrentSnackBar()
        ..showSnackBar(
          SnackBar(content: Text('Gagal memperbarui notifikasi: $e')),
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
    AppColorPalette c,
    String type,
  ) {
    switch (type.toUpperCase()) {
      case 'MARKET_UPDATE':
        return (
          icon: Icons.trending_up_rounded,
          fg: c.success,
          bg: c.successBg,
          label: 'Pasar',
        );
      case 'PREDICTION':
        return (
          icon: Icons.analytics_rounded,
          fg: c.accent,
          bg: c.accentBg,
          label: 'Prediksi',
        );
      default:
        return (
          icon: Icons.campaign_rounded,
          fg: c.textPrimary,
          bg: c.surfaceMuted,
          label: 'Sistem',
        );
    }
  }

  AppBar _buildSecondaryAppBar(
    AppColorPalette c, {
    int unreadCount = 0,
  }) {
    return AppBar(
      leading: Navigator.canPop(context)
          ? IconButton(
              icon: Icon(Icons.arrow_back_rounded, color: c.textPrimary),
              onPressed: () => Navigator.pop(context),
            )
          : null,
      title: Text(
        'Notifikasi',
        style: AppTypography.sectionHeader.copyWith(color: c.textPrimary),
      ),
      backgroundColor: c.surface,
      elevation: 0,
      scrolledUnderElevation: 0,
      bottom: PreferredSize(
        preferredSize: const Size.fromHeight(1),
        child: Divider(height: 1, thickness: 1, color: c.border),
      ),
      actions: [
        if (unreadCount > 0)
          IconButton(
            tooltip: 'Tandai semua dibaca',
            onPressed: _markAllAsRead,
            icon: Icon(Icons.done_all_rounded, color: c.accent),
          ),
      ],
    );
  }

  Widget _buildGuestState(AppColorPalette c) {
    return Scaffold(
      backgroundColor: c.canvas,
      appBar: _buildSecondaryAppBar(c),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(AppSizes.xl),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(AppSizes.lg),
                decoration: BoxDecoration(
                  color: c.surfaceMuted,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.notifications_paused_outlined,
                  size: 56,
                  color: c.textHint,
                ),
              ),
              const SizedBox(height: AppSizes.base),
              Text(
                'Masuk untuk Melihat Notifikasi',
                style: AppTypography.sectionHeader.copyWith(
                  color: c.textPrimary,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppSizes.sm),
              Text(
                'Dapatkan pembaruan perkembangan pasar properti, hasil prediksi pertama, dan pengumuman sistem.',
                style: AppTypography.bodySmall.copyWith(color: c.textSecondary),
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
    final c = context.colors;

    return ValueListenableBuilder<bool>(
      valueListenable: AuthSession.loginState,
      builder: (context, isLoggedIn, _) {
        if (!isLoggedIn) {
          return _buildGuestState(c);
        }

        final unreadCount =
            _notifications.where((item) => !item.isRead).length;

        return Scaffold(
          backgroundColor: c.canvas,
          appBar: _buildSecondaryAppBar(c, unreadCount: unreadCount),
          body: _isLoading
              ? const Center(child: CircularProgressIndicator())
              : _notifications.isEmpty
                  ? RefreshIndicator(
                      onRefresh: _loadNotifications,
                      child: ListView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        children: [
                          const SizedBox(height: 140),
                          Icon(
                            Icons.notifications_none_rounded,
                            size: 64,
                            color: c.textHint,
                          ),
                          const SizedBox(height: 12),
                          Center(
                            child: Text(
                              'Belum ada notifikasi',
                              style: AppTypography.sectionHeader.copyWith(
                                color: c.textPrimary,
                              ),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Center(
                            child: Text(
                              'Notifikasi terbaru akan muncul di sini.',
                              style: AppTypography.bodySmall.copyWith(
                                color: c.textSecondary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    )
                  : RefreshIndicator(
                      onRefresh: _loadNotifications,
                      child: ListView.separated(
                        padding: const EdgeInsets.all(AppSizes.base),
                        itemCount: _notifications.length,
                        separatorBuilder: (_, _) =>
                            const SizedBox(height: AppSizes.sm + 2),
                        itemBuilder: (context, index) {
                          final notification = _notifications[index];
                          final badge = _styleForType(c, notification.type);

                          return Container(
                            decoration: BoxDecoration(
                              color: c.surface,
                              borderRadius: BorderRadius.circular(
                                AppSizes.radiusMd,
                              ),
                              border: Border.all(
                                color: notification.isRead
                                    ? c.border
                                    : c.accent.withValues(alpha: 0.40),
                              ),
                            ),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(
                                AppSizes.radiusMd,
                              ),
                              child: Material(
                                color: Colors.transparent,
                                child: InkWell(
                                  onTap: () {
                                    if (!notification.isRead) {
                                      _markAsRead(notification);
                                    }
                                  },
                                  child: IntrinsicHeight(
                                    child: Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.stretch,
                                      children: [
                                        if (!notification.isRead)
                                          Container(width: 3, color: c.accent),
                                        Expanded(
                                          child: Padding(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: AppSizes.base,
                                              vertical: AppSizes.md,
                                            ),
                                            child: Row(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                CircleAvatar(
                                                  backgroundColor: badge.bg,
                                                  child: Icon(
                                                    badge.icon,
                                                    color: badge.fg,
                                                    size: 20,
                                                  ),
                                                ),
                                                const SizedBox(
                                                  width: AppSizes.md,
                                                ),
                                                Expanded(
                                                  child: Column(
                                                    crossAxisAlignment:
                                                        CrossAxisAlignment
                                                            .start,
                                                    children: [
                                                      Row(
                                                        children: [
                                                          Expanded(
                                                            child: Text(
                                                              notification
                                                                  .title,
                                                              style:
                                                                  AppTypography
                                                                      .inputContent
                                                                      .copyWith(
                                                                fontWeight:
                                                                    notification
                                                                            .isRead
                                                                        ? FontWeight
                                                                            .w600
                                                                        : FontWeight
                                                                            .w700,
                                                                color: c
                                                                    .textPrimary,
                                                              ),
                                                            ),
                                                          ),
                                                          const SizedBox(
                                                            width: 6,
                                                          ),
                                                          Container(
                                                            padding:
                                                                const EdgeInsets
                                                                    .symmetric(
                                                              horizontal: 6,
                                                              vertical: 2,
                                                            ),
                                                            decoration:
                                                                BoxDecoration(
                                                              color: badge.bg,
                                                              borderRadius:
                                                                  BorderRadius
                                                                      .circular(
                                                                4,
                                                              ),
                                                            ),
                                                            child: Text(
                                                              badge.label,
                                                              style:
                                                                  AppTypography
                                                                      .captionSmall
                                                                      .copyWith(
                                                                fontSize: 10,
                                                                fontWeight:
                                                                    FontWeight
                                                                        .w600,
                                                                color: badge.fg,
                                                              ),
                                                            ),
                                                          ),
                                                        ],
                                                      ),
                                                      const SizedBox(height: 6),
                                                      Text(
                                                        notification.message,
                                                        style: AppTypography
                                                            .bodySmall
                                                            .copyWith(
                                                          color:
                                                              c.textSecondary,
                                                        ),
                                                      ),
                                                      const SizedBox(height: 6),
                                                      Text(
                                                        _formatDate(
                                                          notification
                                                              .createdAt,
                                                        ),
                                                        style: AppTypography
                                                            .captionSmall
                                                            .copyWith(
                                                          color: c.textHint,
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                                if (!notification.isRead) ...[
                                                  const SizedBox(
                                                    width: AppSizes.sm,
                                                  ),
                                                  Padding(
                                                    padding:
                                                        const EdgeInsets.only(
                                                      top: 4,
                                                    ),
                                                    child: Icon(
                                                      Icons.circle,
                                                      size: 9,
                                                      color: c.accent,
                                                    ),
                                                  ),
                                                ],
                                              ],
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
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

import 'package:flutter/material.dart';

import '../../routes.dart';
import '../constants/app_sizes.dart';
import '../constants/app_typography.dart';
import '../session/auth_session.dart';
import '../theme/app_color_palette.dart';
import '../../features/history/presentation/widgets/history_bottom_sheet.dart';
import '../../features/notification/data/notification_service.dart';
import 'house_price_logo.dart';

/// Header seragam untuk seluruh halaman utama dan sekunder pada aplikasi HousePrice.
/// Memuat Logo + Judul Halaman + tombol Riwayat + tombol Masuk / Notifikasi.
class HousePriceAppBar extends StatelessWidget implements PreferredSizeWidget {
  const HousePriceAppBar({
    super.key,
    required this.title,
    this.showBackButton = false,
    this.showActions = true,
  });

  final String title;
  final bool showBackButton;
  final bool showActions;

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight + 1);

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return AppBar(
      automaticallyImplyLeading: showBackButton,
      leading: showBackButton
          ? Semantics(
              identifier: 'appbar_back_button',
              child: IconButton(
                icon: Icon(Icons.arrow_back_rounded, color: c.textPrimary),
                tooltip: 'Kembali',
                onPressed: () => Navigator.pop(context),
              ),
            )
          : null,
      centerTitle: false,
      backgroundColor: c.surface,
      elevation: 0,
      scrolledUnderElevation: 0,
      titleSpacing: showBackButton ? 0 : AppSizes.base,
      title: Row(
        children: [
          const HousePriceLogo(size: 30),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              title,
              style: AppTypography.sectionHeader.copyWith(color: c.textPrimary),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
      bottom: PreferredSize(
        preferredSize: const Size.fromHeight(1),
        child: Divider(height: 1, thickness: 1, color: c.border),
      ),
      actions: showActions
          ? [
              Semantics(
                identifier: 'appbar_history_button',
                child: IconButton(
                  icon: Icon(Icons.history_rounded, color: c.textSecondary),
                  tooltip: 'Riwayat',
                  onPressed: () => HistoryBottomSheet.show(context),
                ),
              ),
              ValueListenableBuilder<bool>(
                valueListenable: AuthSession.loginState,
                builder: (context, isLoggedIn, _) {
                  if (!isLoggedIn) {
                    return Semantics(
                      identifier: 'appbar_login_button',
                      child: TextButton.icon(
                        icon: Icon(
                          Icons.login_rounded,
                          size: 18,
                          color: c.accent,
                        ),
                        label: Text(
                          'Masuk',
                          style: AppTypography.caption.copyWith(
                            color: c.accent,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        onPressed: () {
                          Navigator.pushNamed(context, AppRoutes.login);
                        },
                      ),
                    );
                  }

                  return ValueListenableBuilder<int>(
                    valueListenable: NotificationService.unreadCountNotifier,
                    builder: (context, unreadCount, _) {
                      return Stack(
                        clipBehavior: Clip.none,
                        children: [
                          Semantics(
                            identifier: 'appbar_notification_button',
                            child: IconButton(
                              icon: Icon(
                                Icons.notifications_outlined,
                                color: c.textSecondary,
                              ),
                              tooltip: 'Notifikasi',
                              onPressed: () {
                                Navigator.pushNamed(
                                  context,
                                  AppRoutes.notification,
                                ).then((_) {
                                  if (AuthSession.isLoggedIn &&
                                      !AuthSession.isTestMode) {
                                    NotificationService.refreshUnreadCount();
                                  }
                                });
                              },
                            ),
                          ),
                          if (unreadCount > 0)
                            Positioned(
                              right: 6,
                              top: 6,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 5,
                                  vertical: 1.5,
                                ),
                                decoration: BoxDecoration(
                                  color: c.danger,
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(
                                    color: c.surface,
                                    width: 1.5,
                                  ),
                                ),
                                constraints: const BoxConstraints(
                                  minWidth: 18,
                                  minHeight: 16,
                                ),
                                child: Text(
                                  unreadCount > 99 ? '99+' : '$unreadCount',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 10,
                                    fontWeight: FontWeight.w700,
                                    height: 1.1,
                                  ),
                                  textAlign: TextAlign.center,
                                ),
                              ),
                            ),
                        ],
                      );
                    },
                  );
                },
              ),
              const SizedBox(width: AppSizes.xs),
            ]
          : null,
    );
  }
}




import 'package:flutter/foundation.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/api_constants.dart';
import '../../../core/session/auth_session.dart';
import '../domain/notification_model.dart';

class NotificationService {
  NotificationService._();

  /// Jumlah notifikasi belum dibaca yang dibagi antara Home dan tab Notifikasi.
  static final ValueNotifier<int> unreadCountNotifier = ValueNotifier<int>(0);

  /// Mengatur ulang jumlah notifikasi belum dibaca menjadi 0.
  static void resetUnreadCount() {
    unreadCountNotifier.value = 0;
  }

  /// Menyegarkan jumlah notifikasi belum dibaca dari backend secara aman.
  static Future<void> refreshUnreadCount() async {
    if (AuthSession.isTestMode ||
        !AuthSession.isLoggedIn ||
        AuthSession.token == null ||
        AuthSession.token!.startsWith('mock_')) {
      if (!AuthSession.isLoggedIn) {
        unreadCountNotifier.value = 0;
      }
      return;
    }

    try {
      final result = await getNotifications();
      unreadCountNotifier.value = result.unreadCount;
    } catch (_) {
      // Pertahankan nilai sebelumnya jika request gagal.
    }
  }

  /// Mengambil daftar notifikasi dan unread count dari backend.
  static Future<NotificationResponse> getNotifications({
    bool unreadOnly = false,
  }) async {
    final response = await ApiClient.get(
      ApiConstants.notificationsUrl,
      requireAuth: true,
      queryParameters: unreadOnly ? {'unread_only': 'true'} : null,
    );

    final map = response is Map
        ? Map<String, dynamic>.from(response)
        : <String, dynamic>{};
    final data = map['data'] is Map
        ? Map<String, dynamic>.from(map['data'] as Map)
        : <String, dynamic>{};
    final itemsRaw = data['items'] is List
        ? data['items'] as List<dynamic>
        : const <dynamic>[];

    final items = itemsRaw
        .whereType<Map>()
        .map((item) => AppNotification.fromJson(Map<String, dynamic>.from(item)))
        .toList();

    final parsedUnreadCount = (data['unread_count'] as num?)?.toInt() ??
        items.where((item) => !item.isRead).length;

    unreadCountNotifier.value = parsedUnreadCount;

    return NotificationResponse(
      notifications: items,
      unreadCount: parsedUnreadCount,
    );
  }

  /// Mengambil jumlah notifikasi yang belum dibaca.
  static Future<int> getUnreadCount() async {
    final result = await getNotifications();
    return result.unreadCount;
  }

  /// Menandai satu notifikasi sebagai sudah dibaca.
  static Future<void> markAsRead({
    required String notificationId,
  }) async {
    await ApiClient.patch(
      ApiConstants.markNotificationReadUrl(notificationId),
      requireAuth: true,
    );

    if (unreadCountNotifier.value > 0) {
      unreadCountNotifier.value = unreadCountNotifier.value - 1;
    }
  }

  /// Menandai seluruh notifikasi sebagai sudah dibaca.
  static Future<void> markAllAsRead() async {
    await ApiClient.patch(
      ApiConstants.markAllNotificationsReadUrl,
      requireAuth: true,
    );

    unreadCountNotifier.value = 0;
  }
}

/// Hasil pengambilan daftar notifikasi.
class NotificationResponse {
  final List<AppNotification> notifications;
  final int unreadCount;

  const NotificationResponse({
    required this.notifications,
    required this.unreadCount,
  });
}

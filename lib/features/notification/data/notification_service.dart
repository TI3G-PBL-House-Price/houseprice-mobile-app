


import '../domain/notification_model.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_constants.dart';

class NotificationService {
  NotificationService._();

  /// Mengambil daftar notifikasi dan unread count dari backend.
  static Future<NotificationResponse> getNotifications({
    bool unreadOnly = false,
  }) async {
    final response = await ApiClient.get(
      ApiConstants.notificationsUrl,
      requireAuth: true,
      queryParameters: unreadOnly
          ? {'unread_only': 'true'}
          : null,
    );

    final data = response.data['data'] as Map<String, dynamic>;

    final items = (data['items'] as List<dynamic>)
        .map(
          (item) => AppNotification.fromJson(
            Map<String, dynamic>.from(item),
          ),
        )
        .toList();

    return NotificationResponse(
      notifications: items,
      unreadCount: data['unread_count'] as int? ?? 0,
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
      '${ApiConstants.notificationsUrl}/$notificationId/read',
      requireAuth: true,
    );
  }

  /// Menandai seluruh notifikasi sebagai sudah dibaca.
  static Future<void> markAllAsRead() async {
    await ApiClient.patch(
      '${ApiConstants.notificationsUrl}/read-all',
      requireAuth: true,
    );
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

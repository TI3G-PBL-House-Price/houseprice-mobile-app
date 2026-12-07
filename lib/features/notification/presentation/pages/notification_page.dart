
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../data/notification_service.dart';
import '../../domain/notification_model.dart';

class NotificationPage extends StatefulWidget {
  const NotificationPage({super.key});

  @override
  State<NotificationPage> createState() => _NotificationPageState();
}

class _NotificationPageState extends State<NotificationPage> {
  List<AppNotification> _notifications = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadNotifications();
  }

  Future<void> _loadNotifications() async {
    if (mounted) {
      setState(() => _isLoading = true);
    }

    try {
      final result = await NotificationService.getNotifications();

      if (!mounted) return;

      setState(() {
        _notifications = result.notifications;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() => _isLoading = false);

      ScaffoldMessenger.of(context).showSnackBar(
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

      await _loadNotifications();
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal memperbarui notifikasi: $e'),
        ),
      );
    }
  }

  Future<void> _markAllAsRead() async {
    try {
      await NotificationService.markAllAsRead();

      await _loadNotifications();
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal memperbarui notifikasi: $e'),
        ),
      );
    }
  }

  String _formatDate(DateTime date) {
    return DateFormat(
      'dd MMM yyyy, HH:mm',
      'id_ID',
    ).format(date);
  }

  @override
  Widget build(BuildContext context) {
    final unreadCount =
        _notifications.where((item) => !item.isRead).length;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Notifikasi'),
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
          ? const Center(
              child: CircularProgressIndicator(),
            )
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

                      return Card(
                        elevation: 0,
                        color: notification.isRead
                            ? Colors.white
                            : Colors.blue.shade50,
                        child: ListTile(
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 8,
                          ),
                          leading: CircleAvatar(
                            backgroundColor: Colors.blue.shade100,
                            child: Icon(
                              notification.isRead
                                  ? Icons.notifications_none
                                  : Icons.notifications_active,
                              color: Colors.blue.shade800,
                            ),
                          ),
                          title: Text(
                            notification.title,
                            style: TextStyle(
                              fontWeight: notification.isRead
                                  ? FontWeight.w500
                                  : FontWeight.bold,
                            ),
                          ),
                          subtitle: Padding(
                            padding: const EdgeInsets.only(top: 6),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(notification.message),
                                const SizedBox(height: 6),
                                Text(
                                  _formatDate(notification.createdAt),
                                  style: const TextStyle(
                                    fontSize: 11,
                                    color: Colors.grey,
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
                                  color: Colors.blue,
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
  }
}

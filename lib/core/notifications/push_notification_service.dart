import 'dart:async';
import 'dart:io';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import '../../features/notification/data/notification_service.dart'
    hide NotificationResponse;
import '../../main.dart';
import '../../routes.dart';
import '../network/api_client.dart';
import '../network/api_constants.dart';
import '../session/auth_session.dart';

/// Handler pesan FCM saat aplikasi berada di background atau terminated state.
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  try {
    await Firebase.initializeApp();
  } catch (_) {}
}

/// Pengelola push notification FCM & high-importance local notifications Android.
class PushNotificationService {
  PushNotificationService._();

  static const String channelId = 'houseprice_high_importance';
  static const String channelName = 'Notifikasi HousePrice';
  static const String channelDescription =
      'Notifikasi pembaruan pasar, estimasi, dan sistem HousePrice';

  static final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();

  static bool _initialized = false;
  static String? _lastSyncedToken;
  static String? _lastSyncedUserId;

  static StreamSubscription<RemoteMessage>? _onMessageSub;
  static StreamSubscription<RemoteMessage>? _onMessageOpenedSub;
  static StreamSubscription<String>? _onTokenRefreshSub;

  /// Menginisialisasi Firebase, channel notifikasi Android, dan listener FCM.
  static Future<void> init() async {
    if (_initialized ||
        AuthSession.isTestMode ||
        kIsWeb ||
        (!Platform.isAndroid && !Platform.isIOS)) {
      return;
    }

    try {
      await Firebase.initializeApp();
      FirebaseMessaging.onBackgroundMessage(
        firebaseMessagingBackgroundHandler,
      );

      try {
        await _initLocalNotifications();
      } catch (e) {
        debugPrint(
          '[PushNotificationService] Gagal inisialisasi notifikasi lokal: $e',
        );
      }

      _initialized = true;
      _setupListeners();

      WidgetsBinding.instance.addPostFrameCallback((_) {
        unawaited(_requestPermissions());
      });
    } catch (e) {
      debugPrint('[PushNotificationService] Gagal inisialisasi FCM: $e');
    }
  }

  static Future<void> _initLocalNotifications() async {
    await _localNotifications.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      ),
      onDidReceiveNotificationResponse: _onLocalNotificationTap,
    );

    final androidPlugin = _localNotifications
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();
    if (androidPlugin != null) {
      await androidPlugin.createNotificationChannel(
        const AndroidNotificationChannel(
          channelId,
          channelName,
          description: channelDescription,
          importance: Importance.max,
          playSound: true,
        ),
      );
    }
  }

  static Future<void> _requestPermissions() async {
    AuthorizationStatus? status;

    try {
      final settings = await FirebaseMessaging.instance.requestPermission(
        alert: true,
        badge: true,
        sound: true,
      );
      status = settings.authorizationStatus;
    } catch (e) {
      debugPrint(
        '[PushNotificationService] Gagal meminta izin Firebase Messaging: $e',
      );
    }

    if (Platform.isAndroid && status == null) {
      try {
        final androidPlugin = _localNotifications
            .resolvePlatformSpecificImplementation<
                AndroidFlutterLocalNotificationsPlugin>();
        await androidPlugin?.requestNotificationsPermission();
      } catch (e) {
        debugPrint(
          '[PushNotificationService] Gagal meminta izin notifikasi Android: $e',
        );
      }
    }
  }

  static void _setupListeners() {
    _onMessageSub?.cancel();
    _onMessageSub = FirebaseMessaging.onMessage.listen((message) {
      unawaited(_showForegroundNotification(message));
      unawaited(NotificationService.refreshUnreadCount());
    });

    _onMessageOpenedSub?.cancel();
    _onMessageOpenedSub = FirebaseMessaging.onMessageOpenedApp.listen((
      message,
    ) {
      _navigateToRoute(resolveTargetRoute(message.data));
    });

    FirebaseMessaging.instance.getInitialMessage().then((initialMessage) {
      if (initialMessage == null) return;
      final targetRoute = resolveTargetRoute(initialMessage.data);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _navigateToRoute(targetRoute);
      });
    });

    _onTokenRefreshSub?.cancel();
    // Backend FcmPushService mengirim via registration token (Message.token), bukan FID.
    // ignore: deprecated_member_use
    _onTokenRefreshSub = FirebaseMessaging.instance.onTokenRefresh.listen((
      newToken,
    ) {
      if (AuthSession.isLoggedIn) {
        unawaited(syncTokenWithBackend(forceToken: newToken));
      }
    });
  }

  static Future<void> _showForegroundNotification(RemoteMessage message) async {
    final title = message.notification?.title ??
        message.data['title']?.toString() ??
        'HousePrice';
    final body = message.notification?.body ??
        message.data['body']?.toString() ??
        '';
    if (title.trim().isEmpty && body.trim().isEmpty) return;

    final notifId = (message.messageId?.hashCode ??
            DateTime.now().millisecondsSinceEpoch) &
        0x7fffffff;

    try {
      await _localNotifications.show(
        id: notifId,
        title: title,
        body: body,
        notificationDetails: const NotificationDetails(
          android: AndroidNotificationDetails(
            channelId,
            channelName,
            channelDescription: channelDescription,
            importance: Importance.max,
            priority: Priority.high,
            visibility: NotificationVisibility.public,
          ),
        ),
        payload: resolveTargetRoute(message.data),
      );
    } catch (e) {
      debugPrint(
        '[PushNotificationService] Gagal menampilkan notifikasi lokal: $e',
      );
    }
  }

  static void _onLocalNotificationTap(NotificationResponse response) {
    final payloadRoute = response.payload;
    if (payloadRoute != null && payloadRoute == AppRoutes.notification) {
      _navigateToRoute(payloadRoute);
      return;
    }
    _navigateToRoute(AppRoutes.notification);
  }

  static void _navigateToRoute(String routeName) {
    final navigator = HousePriceApp.navigatorKey.currentState;
    if (navigator == null) return;
    navigator.pushNamed(routeName);
  }

  /// Menentukan rute tujuan yang aman dari payload data FCM.
  static String resolveTargetRoute(Map<String, dynamic> data) {
    final rawRoute = data['route']?.toString().trim();
    if (rawRoute == AppRoutes.notification) {
      return rawRoute!;
    }
    return AppRoutes.notification;
  }

  /// Menyinkronkan token FCM perangkat ke backend untuk pengguna aktif.
  static Future<void> syncTokenWithBackend({String? forceToken}) async {
    if (AuthSession.isTestMode || !AuthSession.isLoggedIn || !_initialized) {
      return;
    }

    try {
      // Backend FcmPushService mengirim via registration token (Message.token), bukan FID.
      final rawToken =
          forceToken ??
          // ignore: deprecated_member_use
          await FirebaseMessaging.instance.getToken();
      final token = rawToken?.trim();
      if (token == null || token.isEmpty) return;

      final currentUserKey =
          AuthSession.currentUserId ?? AuthSession.currentUserEmail ?? '';
      if (_lastSyncedUserId == currentUserKey && _lastSyncedToken == token) {
        return;
      }

      await ApiClient.post(
        ApiConstants.fcmTokenUrl,
        body: {'fcm_token': token},
        requireAuth: true,
      );

      _lastSyncedUserId = currentUserKey;
      _lastSyncedToken = token;
    } catch (e) {
      debugPrint('[PushNotificationService] Gagal sinkronisasi token FCM: $e');
    }
  }

  /// Menghapus cache sinkronisasi token FCM saat sesi pengguna berakhir.
  static void resetSyncCache() {
    _lastSyncedToken = null;
    _lastSyncedUserId = null;
  }
}

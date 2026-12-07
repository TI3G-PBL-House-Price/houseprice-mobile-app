import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:houseprice_mobile_app/core/failures.dart';
import 'package:houseprice_mobile_app/core/network/api_client.dart';
import 'package:houseprice_mobile_app/core/network/api_constants.dart';
import 'package:houseprice_mobile_app/core/notifications/push_notification_service.dart';
import 'package:houseprice_mobile_app/core/session/auth_session.dart';
import 'package:houseprice_mobile_app/features/history/data/history_record.dart';
import 'package:houseprice_mobile_app/features/history/data/history_storage.dart';
import 'package:houseprice_mobile_app/features/notification/data/notification_service.dart';
import 'package:houseprice_mobile_app/features/notification/domain/notification_model.dart';
import 'package:houseprice_mobile_app/features/profile/data/profile_service.dart';
import 'package:houseprice_mobile_app/features/profile/domain/user_profile.dart';
import 'package:houseprice_mobile_app/main.dart';
import 'package:houseprice_mobile_app/routes.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    ApiClient.onUnauthorized = null;
    ApiClient.client = http.Client();
    NotificationService.resetUnreadCount();
    await AuthSession.clearLocalSession();
  });

  tearDown(() async {
    ApiClient.onUnauthorized = null;
    ApiClient.client = http.Client();
    NotificationService.resetUnreadCount();
    await AuthSession.clearLocalSession();
  });

  group('Bugfix & Backend Alignment Regressions', () {
    test(
      'BUG-06: AppNotification.fromJson handles null created_at & NotificationService parses decoded Map',
      () async {
        final fallbackNotif = AppNotification.fromJson({
          'id': 'notif-null-date',
          'title': 'Selamat Datang di HousePrice!',
          'message': 'Halo Budi',
          'type': 'SYSTEM',
          'is_read': false,
          'created_at': null,
        });

        expect(fallbackNotif.id, 'notif-null-date');
        expect(fallbackNotif.title, 'Selamat Datang di HousePrice!');
        expect(fallbackNotif.isRead, isFalse);

        AuthSession.token = 'jwt_valid_token';
        AuthSession.isLoggedIn = true;

        ApiClient.client = MockClient((request) async {
          expect(request.url.path, '/api/v1/notifications');
          return http.Response(
            jsonEncode({
              'status': 'success',
              'data': {
                'unread_count': 2,
                'items': [
                  {
                    'id': 'n-1',
                    'title': 'Selamat Datang di HousePrice!',
                    'message': 'Akun siap digunakan',
                    'type': 'SYSTEM',
                    'is_read': false,
                    'created_at': '2026-12-01T10:00:00Z',
                  },
                  {
                    'id': 'n-2',
                    'title': 'Update Pasar',
                    'message': 'Statistik Q4 diperbarui',
                    'type': 'MARKET_UPDATE',
                    'is_read': false,
                    'created_at': null,
                  },
                ],
              },
            }),
            200,
          );
        });

        final res = await NotificationService.getNotifications();
        expect(res.unreadCount, 2);
        expect(res.notifications.length, 2);
        expect(res.notifications[0].id, 'n-1');
        expect(res.notifications[1].type, 'MARKET_UPDATE');
        expect(NotificationService.unreadCountNotifier.value, 2);
      },
    );

    test(
      'BUG-03 & BE-08: ProfileService.updateProfile parses PUT response directly without second GET /me on password change',
      () async {
        // Backend /me and /profile omit is_active; parser must default to true.
        final parsedWithoutFlag = UserProfile.fromJson({
          'id': 'u-1',
          'full_name': 'Budi Santoso',
          'email': 'budi@example.com',
          'phone_number': null,
          'created_at': '2026-12-01T08:00:00Z',
        });
        expect(parsedWithoutFlag.isActive, isTrue);

        AuthSession.token = 'jwt_active_before_pwd_change';
        AuthSession.currentUserId = 'u-1';
        AuthSession.currentUserEmail = 'budi@example.com';
        AuthSession.currentUserName = 'Budi Lama';
        AuthSession.isLoggedIn = true;

        final calledEndpoints = <String>[];

        ApiClient.client = MockClient((request) async {
          calledEndpoints.add('${request.method} ${request.url.path}');
          expect(request.method, 'PUT');
          expect(request.url.path, '/api/v1/auth/profile');

          return http.Response(
            jsonEncode({
              'status': 'success',
              'message': 'Profil berhasil diperbarui',
              'data': {
                'id': 'u-1',
                'full_name': 'Budi Baru',
                'email': 'budi@example.com',
                'phone_number': '081234567890',
                'created_at': '2026-12-01T08:00:00Z',
              },
            }),
            200,
          );
        });

        final result = await ProfileService.updateProfile(
          fullName: 'Budi Baru',
          phoneNumber: '081234567890',
          currentPassword: 'PasswordLama123',
          newPassword: 'PasswordBaru123',
        );

        expect(calledEndpoints, ['PUT /api/v1/auth/profile']);
        expect(result.passwordChanged, isTrue);
        expect(result.profile.fullName, 'Budi Baru');
        expect(result.profile.phoneNumber, '081234567890');
        expect(result.profile.isActive, isTrue);
      },
    );

    test(
      'GAP-01: ApiClient HTTP 401 clears session, history, unread count, and invokes onUnauthorized',
      () async {
        AuthSession.currentUserId = 'u-401';
        AuthSession.currentUserEmail = 'expired@example.com';
        AuthSession.token = 'expired_jwt';
        AuthSession.isLoggedIn = true;
        NotificationService.unreadCountNotifier.value = 3;

        await HistoryStorage.add(
          HistoryRecord(
            type: 'kpr',
            location: 'Simulasi KPR - 10 Tahun',
            result: 7500000,
            date: DateTime(2026, 12, 1),
          ),
        );
        expect(HistoryStorage.records, isNotEmpty);

        var unauthorizedTriggered = 0;
        ApiClient.onUnauthorized = () {
          unauthorizedTriggered++;
        };

        ApiClient.client = MockClient((_) async {
          return http.Response(
            jsonEncode({
              'status': 'error',
              'message': 'Token sudah dicabut atau kedaluwarsa',
            }),
            401,
          );
        });

        await expectLater(
          ApiClient.get(ApiConstants.profileUrl, requireAuth: true),
          throwsA(isA<AuthFailure>()),
        );

        expect(unauthorizedTriggered, 1);
        expect(AuthSession.isLoggedIn, isFalse);
        expect(AuthSession.token, isNull);
        expect(HistoryStorage.records, isEmpty);
        expect(NotificationService.unreadCountNotifier.value, 0);
      },
    );

    test(
      'BUG-02 & BE-04: HistoryStorage.replacePredictionRecords swaps remote predictions while preserving local KPR records per account',
      () async {
        AuthSession.currentUserId = 'u-hist-a';
        AuthSession.currentUserEmail = 'a@example.com';
        AuthSession.isLoggedIn = true;

        await HistoryStorage.add(
          HistoryRecord(
            type: 'prediksi',
            location: 'Jakarta Lama - Tebet',
            result: 1500000000,
            date: DateTime(2026, 11, 20),
          ),
        );
        await HistoryStorage.add(
          HistoryRecord(
            type: 'kpr',
            location: 'Simulasi KPR - 20 Tahun',
            result: 8500000,
            date: DateTime(2026, 12, 2),
          ),
        );

        await HistoryStorage.replacePredictionRecords([
          HistoryRecord(
            type: 'prediksi',
            location: 'Jakarta Selatan - Kemang',
            result: 4200000000,
            date: DateTime(2026, 12, 3),
            remoteId: 'pred-uuid-1',
            bed: 4,
            bath: 3,
            carport: 2,
            surfaceArea: 180,
            buildingArea: 150,
            modelVersion: 'v2.0.0',
          ),
        ]);

        expect(HistoryStorage.records.length, 2);
        expect(HistoryStorage.records[0].location, 'Jakarta Selatan - Kemang');
        expect(HistoryStorage.records[0].bed, 4);
        expect(HistoryStorage.records[0].surfaceArea, 180);
        expect(HistoryStorage.records[1].type, 'kpr');
        expect(HistoryStorage.records[1].location, 'Simulasi KPR - 20 Tahun');

        // Switching account shows separate empty history
        AuthSession.currentUserId = 'u-hist-b';
        AuthSession.currentUserEmail = 'b@example.com';
        await HistoryStorage.load();
        expect(HistoryStorage.records, isEmpty);
      },
    );

    testWidgets(
      'GAP-02 & BUG-05: Tapping Profil opens guest view, Kewajaran tab prompts login, and Home Cek Kewajaran card enforces auth then opens CekKewajaranPage',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(1080, 2400);
        tester.view.devicePixelRatio = 2.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        await tester.pumpWidget(
          const HousePriceApp(initialRoute: AppRoutes.main),
        );
        await tester.pumpAndSettle();

        // Guest tapping Profil tab sees ProfilePage guest view (not blocked)
        await tester.tap(find.text('Profil'));
        await tester.pumpAndSettle();
        expect(find.text('Masuk ke Akun Anda'), findsOneWidget);

        // Guest tapping Kewajaran tab redirects to Login
        await tester.tap(find.text('Kewajaran'));
        await tester.pumpAndSettle();
        expect(find.text('Selamat Datang'), findsOneWidget);

        // Return to Beranda, tap Cek Kewajaran as guest -> Login
        Navigator.of(tester.element(find.text('Selamat Datang'))).pop();
        await tester.pumpAndSettle();
        await tester.tap(find.text('Beranda'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Cek Kewajaran'));
        await tester.pumpAndSettle();
        expect(find.text('Selamat Datang'), findsOneWidget);

        // Return to Beranda, sign in, tap Cek Kewajaran -> CekKewajaranPage
        Navigator.of(tester.element(find.text('Selamat Datang'))).pop();
        await tester.pumpAndSettle();

        AuthSession.currentUserId = 'u-kewajaran';
        AuthSession.currentUserEmail = 'kewajaran@example.com';
        AuthSession.token = 'mock_token_kewajaran';
        AuthSession.isLoggedIn = true;

        await tester.tap(find.text('Cek Kewajaran'));
        await tester.pumpAndSettle();
        expect(find.text('Cek Kewajaran Harga'), findsWidgets);
        expect(find.text('Evaluasi Kewajaran'), findsOneWidget);
      },
    );

    test(
      'FCM: PushNotificationService safely no-ops in test mode and resolves target routes',
      () async {
        expect(AuthSession.isTestMode, isTrue);

        var httpCallCount = 0;
        ApiClient.client = MockClient((_) async {
          httpCallCount++;
          return http.Response('{}', 200);
        });

        AuthSession.isLoggedIn = true;
        AuthSession.token = 'jwt_for_fcm_test';

        await PushNotificationService.init();
        await PushNotificationService.syncTokenWithBackend(
          forceToken: 'fake-fcm-device-token',
        );
        PushNotificationService.resetSyncCache();

        expect(httpCallCount, 0);
        expect(
          PushNotificationService.resolveTargetRoute({
            'route': AppRoutes.notification,
          }),
          AppRoutes.notification,
        );
        expect(
          PushNotificationService.resolveTargetRoute({}),
          AppRoutes.notification,
        );
        expect(
          PushNotificationService.resolveTargetRoute({
            'route': '/unknown-route',
          }),
          AppRoutes.notification,
        );
      },
    );
  });
}

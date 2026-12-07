import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../features/history/data/history_storage.dart';
import '../../features/notification/data/notification_service.dart';
import '../failures.dart';
import '../network/api_client.dart';
import '../network/api_constants.dart';
import '../notifications/push_notification_service.dart';

/// Pengelola sesi autentikasi pengguna.
/// JWT disimpan menggunakan FlutterSecureStorage.
/// Data profil non-rahasia disimpan menggunakan SharedPreferences.
class AuthSession {
  AuthSession._();

  static const String _prefTokenKey = 'auth_token_jwt';
  static const String _prefEmailKey = 'auth_user_email';
  static const String _prefNameKey = 'auth_user_name';
  static const String _prefUserIdKey = 'auth_user_id';
  static const String _prefPhoneKey = 'auth_user_phone';

  static const FlutterSecureStorage _secureStorage = FlutterSecureStorage();

  /// Status login reaktif untuk kebutuhan UI.
  static final ValueNotifier<bool> loginState = ValueNotifier<bool>(false);

  static final List<VoidCallback> _sessionClearedListeners = [];

  /// Daftarkan listener yang dipanggil saat sesi lokal dibersihkan.
  static void addSessionClearedListener(VoidCallback listener) {
    if (!_sessionClearedListeners.contains(listener)) {
      _sessionClearedListeners.add(listener);
    }
  }

  /// Hapus listener pembersihan sesi.
  static void removeSessionClearedListener(VoidCallback listener) {
    _sessionClearedListeners.remove(listener);
  }

  /// Kompatibilitas dengan kode lama.
  static bool get isLoggedIn => loginState.value;

  static set isLoggedIn(bool value) {
    loginState.value = value;
  }

  /// Token JWT Bearer dari Flask backend.
  static String? token;

  /// Informasi pengguna yang sedang login.
  static String? currentUserId;
  static String? currentUserEmail;
  static String? currentUserName;
  static String? currentUserPhone;

  /// Akun mock untuk unit/widget testing.
  static final Map<String, Map<String, String>> registeredAccounts = {};

  static Map<String, Map<String, String>> get mockAccounts =>
      registeredAccounts;

  /// Mendeteksi lingkungan flutter test.
  static bool get isTestMode {
    try {
      return Platform.environment.containsKey('FLUTTER_TEST');
    } catch (_) {
      return false;
    }
  }

  /// Membaca sesi tersimpan saat startup.
  /// Token lama dari SharedPreferences dimigrasikan ke secure storage.
  static Future<void> init() async {
    if (isTestMode && isLoggedIn && token != null && token!.isNotEmpty) {
      return;
    }

    try {
      final prefs = await SharedPreferences.getInstance();

      String? savedToken;
      if (!isTestMode) {
        savedToken = await _secureStorage.read(key: _prefTokenKey);
      }

      // Migrasi token lama.
      if (savedToken == null || savedToken.isEmpty) {
        final legacyToken = prefs.getString(_prefTokenKey);

        if (legacyToken != null &&
            legacyToken.isNotEmpty &&
            !legacyToken.startsWith('mock_')) {
          if (!isTestMode) {
            try {
              await _secureStorage.write(
                key: _prefTokenKey,
                value: legacyToken,
              );

              savedToken = legacyToken;

              // Hapus token lama hanya setelah berhasil disimpan.
              await prefs.remove(_prefTokenKey);
            } catch (_) {
              // Tetap gunakan token lama dalam memori jika migrasi gagal.
              savedToken = legacyToken;
            }
          } else {
            savedToken = legacyToken;
          }
        }
      }

      final savedEmail = prefs.getString(_prefEmailKey);
      final savedName = prefs.getString(_prefNameKey);
      final savedUserId = prefs.getString(_prefUserIdKey);
      final savedPhone = prefs.getString(_prefPhoneKey);

      if (savedToken != null &&
          savedToken.isNotEmpty &&
          !savedToken.startsWith('mock_')) {
        token = savedToken;
        currentUserEmail = savedEmail;
        currentUserName = savedName;
        currentUserId = savedUserId;
        currentUserPhone = savedPhone;
        isLoggedIn = true;
      } else {
        token = null;
        currentUserEmail = null;
        currentUserName = null;
        currentUserId = null;
        currentUserPhone = null;
        isLoggedIn = false;
      }
    } catch (_) {
      // Jangan menganggap pengguna login jika sesi gagal dibaca.
      token = null;
      currentUserEmail = null;
      currentUserName = null;
      currentUserId = null;
      currentUserPhone = null;
      isLoggedIn = false;
    }
  }

  /// Menyimpan JWT dan informasi profil pengguna.
  static Future<void> _persistSession({
    required String jwtToken,
    required String email,
    required String name,
    String? userId,
    String? phoneNumber,
  }) async {
    // Simpan JWT terlebih dahulu ke secure storage (dilewati saat test mode).
    if (!isTestMode) {
      try {
        await _secureStorage.write(key: _prefTokenKey, value: jwtToken);
      } catch (_) {}
    }

    final prefs = await SharedPreferences.getInstance();

    await prefs.setString(_prefEmailKey, email);
    await prefs.setString(_prefNameKey, name);

    if (userId != null) {
      await prefs.setString(_prefUserIdKey, userId);
    } else {
      await prefs.remove(_prefUserIdKey);
    }

    if (phoneNumber != null) {
      await prefs.setString(_prefPhoneKey, phoneNumber);
    } else {
      await prefs.remove(_prefPhoneKey);
    }

    token = jwtToken;
    currentUserEmail = email;
    currentUserName = name;
    currentUserId = userId;
    currentUserPhone = phoneNumber;

    isLoggedIn = true;
  }

  /// Memperbarui cache profil lokal setelah pembaruan profil berhasil.
  static Future<void> updateLocalProfileCache({
    required String fullName,
    String? phoneNumber,
    String? userId,
    String? email,
  }) async {
    final cleanName = fullName.trim();
    final cleanPhone =
        (phoneNumber != null && phoneNumber.trim().isNotEmpty)
            ? phoneNumber.trim()
            : null;

    currentUserName = cleanName;
    currentUserPhone = cleanPhone;

    if (userId != null && userId.isNotEmpty) {
      currentUserId = userId;
    }

    if (email != null && email.trim().isNotEmpty) {
      currentUserEmail = email.trim().toLowerCase();
    }

    try {
      final prefs = await SharedPreferences.getInstance();

      await prefs.setString(_prefNameKey, cleanName);

      if (cleanPhone != null) {
        await prefs.setString(_prefPhoneKey, cleanPhone);
      } else {
        await prefs.remove(_prefPhoneKey);
      }

      if (currentUserId != null) {
        await prefs.setString(_prefUserIdKey, currentUserId!);
      }

      if (currentUserEmail != null) {
        await prefs.setString(_prefEmailKey, currentUserEmail!);
      }
    } catch (_) {}
  }

  /// Login menggunakan REST API Flask.
  static Future<String?> loginWithBackend(String email, String password) async {
    final cleanEmail = email.toLowerCase().trim();

    try {
      final response = await ApiClient.post(
        ApiConstants.loginUrl,
        body: {'email': cleanEmail, 'password': password},
        requireAuth: false,
      );

      if (response is Map && response['status'] == 'success') {
        final data = response['data'] as Map<String, dynamic>? ?? {};
        final jwtToken = data['access_token'] as String? ?? '';

        if (jwtToken.isEmpty) {
          return 'Token akses tidak ditemukan pada respon server.';
        }

        final userObj = data['user'] as Map<String, dynamic>? ?? {};

        final name =
            userObj['full_name'] as String? ?? cleanEmail.split('@').first;

        final userId = userObj['id']?.toString();
        final phoneNumber = userObj['phone_number']?.toString();

        await _persistSession(
          jwtToken: jwtToken,
          email: cleanEmail,
          name: name,
          userId: userId,
          phoneNumber: phoneNumber,
        );

        unawaited(PushNotificationService.syncTokenWithBackend());

        return null;
      }

      return response is Map
          ? (response['message']?.toString() ?? 'Gagal masuk akun')
          : 'Respon server tidak valid';
    } on AuthFailure catch (e) {
      return e.message;
    } on ValidationFailure catch (e) {
      return e.message;
    } on NetworkFailure catch (e) {
      return '${e.message}. Pastikan backend Flask aktif di ${ApiConstants.baseUrl}';
    } on Failure catch (e) {
      return e.message;
    } catch (e) {
      return 'Gagal terhubung ke backend: $e';
    }
  }

  /// Registrasi akun menggunakan REST API Flask.
  static Future<String?> registerWithBackend({
    required String name,
    required String email,
    required String password,
    required String confirmPassword,
    String? phoneNumber,
  }) async {
    final cleanEmail = email.toLowerCase().trim();

    try {
      final response = await ApiClient.post(
        ApiConstants.registerUrl,
        body: {
          'full_name': name.trim(),
          'email': cleanEmail,
          'password': password,
          'confirm_password': confirmPassword,
          if (phoneNumber != null && phoneNumber.isNotEmpty)
            'phone_number': phoneNumber.trim(),
        },
        requireAuth: false,
      );

      if (response is Map &&
          (response['status'] == 'success' || response['data'] != null)) {
        unawaited(PushNotificationService.syncTokenWithBackend());
        return null;
      }

      return response is Map
          ? (response['message']?.toString() ?? 'Pendaftaran akun gagal')
          : 'Respon server tidak valid';
    } on ValidationFailure catch (e) {
      return e.message;
    } on AuthFailure catch (e) {
      return e.message;
    } on NetworkFailure catch (e) {
      return '${e.message}. Pastikan backend Flask aktif di ${ApiConstants.baseUrl}';
    } on Failure catch (e) {
      return e.message;
    } catch (e) {
      return 'Koneksi backend gagal: $e';
    }
  }

  /// Memvalidasi token ke backend.
  static Future<bool> verifySession() async {
    if (!isLoggedIn || token == null || token!.isEmpty) {
      return false;
    }

    if (isTestMode || token!.startsWith('mock_')) {
      return true;
    }

    try {
      final response = await ApiClient.get(
        ApiConstants.profileUrl,
        requireAuth: true,
      );

      if (response is Map && response['status'] == 'success') {
        final data = response['data'] as Map<String, dynamic>? ?? {};

        currentUserName = data['full_name']?.toString() ?? currentUserName;
        currentUserEmail = data['email']?.toString() ?? currentUserEmail;
        currentUserPhone = data['phone_number']?.toString() ?? currentUserPhone;
        currentUserId = data['id']?.toString() ?? currentUserId;

        unawaited(PushNotificationService.syncTokenWithBackend());

        return true;
      }

      return false;
    } on AuthFailure {
      await clearLocalSession();
      return false;
    } catch (_) {
      // Gangguan jaringan sementara tidak langsung mengakhiri sesi.
      return true;
    }
  }

  /// Login mock untuk unit/widget testing.
  static String? login(String email, String password) {
    final cleanEmail = email.toLowerCase().trim();
    final account = registeredAccounts[cleanEmail];

    if (account == null) {
      return 'Email belum terdaftar. Silakan daftar akun baru terlebih dahulu.';
    }

    if (account['password'] != password) {
      return 'Kata sandi yang Anda masukkan salah.';
    }

    currentUserEmail = cleanEmail;
    currentUserName = account['name'];
    token = 'mock_jwt_token_${DateTime.now().millisecondsSinceEpoch}';

    isLoggedIn = true;

    return null;
  }

  /// Mendaftarkan akun mock untuk testing.
  static void register({
    required String name,
    required String email,
    required String password,
  }) {
    final cleanEmail = email.toLowerCase().trim();

    registeredAccounts[cleanEmail] = {
      'name': name.trim(),
      'password': password,
    };
  }

  /// Menghapus sesi lokal dan seluruh data profil tersimpan.
  static Future<void> clearLocalSession() async {
    // Perbarui UI terlebih dahulu.
    isLoggedIn = false;

    token = null;
    currentUserEmail = null;
    currentUserName = null;
    currentUserPhone = null;
    currentUserId = null;

    HistoryStorage.clearMemory();
    NotificationService.resetUnreadCount();
    PushNotificationService.resetSyncCache();
    for (final listener in List<VoidCallback>.from(_sessionClearedListeners)) {
      try {
        listener();
      } catch (_) {}
    }

    if (!isTestMode) {
      try {
        await _secureStorage.delete(key: _prefTokenKey);
      } catch (_) {}
    }

    try {
      final prefs = await SharedPreferences.getInstance();

      await prefs.remove(_prefTokenKey);
      await prefs.remove(_prefEmailKey);
      await prefs.remove(_prefNameKey);
      await prefs.remove(_prefUserIdKey);
      await prefs.remove(_prefPhoneKey);
    } catch (_) {}
  }

  /// Logout dari backend dan menghapus sesi lokal.
  static Future<void> logout() async {
    if (token != null && !token!.startsWith('mock_')) {
      try {
        await ApiClient.post(ApiConstants.logoutUrl, requireAuth: true);
      } catch (_) {}
    }

    await clearLocalSession();
  }

  /// Memeriksa apakah rute memerlukan autentikasi.
  static bool requiresAuth(String routeName) {
    const protectedRoutes = [
      '/predict-form',
      '/predict-result',
      '/kpr-form',
      '/kpr-result',
      '/notification',
      '/cek-kewajaran',
    ];

    return protectedRoutes.contains(routeName);
  }
}

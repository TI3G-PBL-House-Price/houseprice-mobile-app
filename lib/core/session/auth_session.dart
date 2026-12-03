import 'dart:io';
import 'package:shared_preferences/shared_preferences.dart';

import '../failures.dart';
import '../network/api_client.dart';
import '../network/api_constants.dart';

/// Pengelola sesi autentikasi pengguna (JWT Token & Sinkronisasi Backend Flask).
/// Mendukung persistensi sesi dengan SharedPreferences serta mode mock
/// khusus unit/widget testing tanpa server backend aktif.
class AuthSession {
  AuthSession._();

  static const String _prefTokenKey = 'auth_token_jwt';
  static const String _prefEmailKey = 'auth_user_email';
  static const String _prefNameKey = 'auth_user_name';
  static const String _prefUserIdKey = 'auth_user_id';
  static const String _prefPhoneKey = 'auth_user_phone';

  /// Token JWT Bearer dari Flask backend.
  static String? token;

  /// ID Pengguna di basis data PostgreSQL backend.
  static String? currentUserId;

  /// Status autentikasi pengguna saat ini.
  static bool isLoggedIn = false;

  /// Informasi profil pengguna yang sedang login saat ini.
  static String? currentUserEmail;
  static String? currentUserName;
  static String? currentUserPhone;

  /// Penyimpanan akun untuk pengujian unit/widget test lokal.
  static final Map<String, Map<String, String>> registeredAccounts = {};

  /// Alias mockAccounts untuk kompatibilitas.
  static Map<String, Map<String, String>> get mockAccounts => registeredAccounts;

  /// Mendeteksi apakah aplikasi sedang berjalan di lingkungan pengujian (flutter test).
  static bool get isTestMode {
    try {
      return Platform.environment.containsKey('FLUTTER_TEST');
    } catch (_) {
      return false;
    }
  }

  /// Inisialisasi awal membaca sesi tersimpan di SharedPreferences (saat startup).
  static Future<void> init() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final savedToken = prefs.getString(_prefTokenKey);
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
      }
    } catch (_) {}
  }

  /// Menyimpan sesi JWT ke SharedPreferences perangkat.
  static Future<void> _persistSession({
    required String jwtToken,
    required String email,
    required String name,
    String? userId,
    String? phoneNumber,
  }) async {
    token = jwtToken;
    currentUserEmail = email;
    currentUserName = name;
    currentUserId = userId;
    currentUserPhone = phoneNumber;
    isLoggedIn = true;

    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_prefTokenKey, jwtToken);
      await prefs.setString(_prefEmailKey, email);
      await prefs.setString(_prefNameKey, name);
      if (userId != null) {
        await prefs.setString(_prefUserIdKey, userId);
      }
      if (phoneNumber != null) {
        await prefs.setString(_prefPhoneKey, phoneNumber);
      }
    } catch (_) {}
  }

  /// Login asinkron terintegrasi dengan REST API Flask Backend (`POST /api/v1/auth/login`).
  /// Otomatis menyimpan Bearer JWT Token dan data profil pengguna.
  static Future<String?> loginWithBackend(String email, String password) async {
    final cleanEmail = email.toLowerCase().trim();
    try {
      final response = await ApiClient.post(
        ApiConstants.loginUrl,
        body: {
          'email': cleanEmail,
          'password': password,
        },
        requireAuth: false,
      );

      if (response is Map && response['status'] == 'success') {
        final data = response['data'] as Map<String, dynamic>? ?? {};
        final jwtToken = data['access_token'] as String? ?? '';
        if (jwtToken.isEmpty) {
          return 'Token akses tidak ditemukan pada respon server.';
        }
        final userObj = data['user'] as Map<String, dynamic>? ?? {};

        final name = userObj['full_name'] as String? ?? cleanEmail.split('@').first;
        final userId = userObj['id']?.toString();
        final phoneNumber = userObj['phone_number']?.toString();

        await _persistSession(
          jwtToken: jwtToken,
          email: cleanEmail,
          name: name,
          userId: userId,
          phoneNumber: phoneNumber,
        );

        return null; // Berhasil tanpa error
      } else {
        return response is Map
            ? (response['message']?.toString() ?? 'Gagal masuk akun')
            : 'Respon server tidak valid';
      }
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

  /// Registrasi akun asinkron terintegrasi dengan REST API Flask Backend (`POST /api/v1/auth/register`).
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
        return null;
      } else {
        return response is Map
            ? (response['message']?.toString() ?? 'Pendaftaran akun gagal')
            : 'Respon server tidak valid';
      }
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

  /// Memvalidasi sesi token aktif ke backend (`GET /api/v1/auth/me`).
  /// Mengembalikan true jika sesi valid, atau false (dan menghapus sesi) jika 401/expired.
  static Future<bool> verifySession() async {
    if (!isLoggedIn || token == null || token!.isEmpty) {
      return false;
    }
    if (isTestMode || token!.startsWith('mock_')) {
      return true;
    }
    try {
      final response = await ApiClient.get(ApiConstants.profileUrl, requireAuth: true);
      if (response is Map && response['status'] == 'success') {
        final data = response['data'] as Map<String, dynamic>? ?? {};
        currentUserName = data['full_name']?.toString() ?? currentUserName;
        currentUserEmail = data['email']?.toString() ?? currentUserEmail;
        currentUserPhone = data['phone_number']?.toString() ?? currentUserPhone;
        currentUserId = data['id']?.toString() ?? currentUserId;
        return true;
      }
      return false;
    } on AuthFailure {
      await clearLocalSession();
      return false;
    } catch (_) {
      // Jangan logout jika hanya gangguan jaringan sementara
      return true;
    }
  }

  /// Memverifikasi kredensial akun terdaftar untuk login (Sinkron / Mock untuk widget test).
  /// Mengembalikan pesan kesalahan jika gagal, atau null jika berhasil.
  static String? login(String email, String password) {
    final cleanEmail = email.toLowerCase().trim();
    final account = registeredAccounts[cleanEmail];
    if (account == null) {
      return 'Email belum terdaftar. Silakan daftar akun baru terlebih dahulu.';
    }
    if (account['password'] != password) {
      return 'Kata sandi yang Anda masukkan salah.';
    }
    isLoggedIn = true;
    currentUserEmail = cleanEmail;
    currentUserName = account['name'];
    token = 'mock_jwt_token_${DateTime.now().millisecondsSinceEpoch}';
    return null;
  }

  /// Mendaftarkan akun baru ke dalam sesi memori lokal (untuk widget test).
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

  /// Menghapus token & status sesi lokal tanpa memanggil API logout.
  static Future<void> clearLocalSession() async {
    isLoggedIn = false;
    currentUserEmail = null;
    currentUserName = null;
    currentUserPhone = null;
    currentUserId = null;
    token = null;

    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_prefTokenKey);
      await prefs.remove(_prefEmailKey);
      await prefs.remove(_prefNameKey);
      await prefs.remove(_prefUserIdKey);
      await prefs.remove(_prefPhoneKey);
    } catch (_) {}
  }

  /// Mengeluarkan sesi pengguna (logout) dan menghapus token JWT.
  static Future<void> logout() async {
    if (token != null && !token!.startsWith('mock_')) {
      try {
        await ApiClient.post(ApiConstants.logoutUrl, requireAuth: true);
      } catch (_) {}
    }

    await clearLocalSession();
  }

  /// Memeriksa apakah fitur/rute memerlukan login.
  static bool requiresAuth(String routeName) {
    const protectedRoutes = [
      '/predict-form',
      '/predict-result',
      '/kpr-form',
      '/kpr-result',
    ];
    return protectedRoutes.contains(routeName);
  }
}

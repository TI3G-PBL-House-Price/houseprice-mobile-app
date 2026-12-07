import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../failures.dart';
import '../session/auth_session.dart';
import 'api_constants.dart';

/// Client HTTP terpusat untuk komunikasi dengan backend Flask HousePrice.
class ApiClient {
  ApiClient._();

  static http.Client _client = http.Client();

  /// Callback global ketika terjadi HTTP 401 (sesi kedaluwarsa / dicabut).
  static void Function()? onUnauthorized;

  /// Mencegah beberapa request 401 menghapus sesi secara bersamaan.
  static bool _isHandlingUnauthorized = false;

  /// Setter client untuk keperluan mock testing.
  static set client(http.Client customClient) {
    _client = customClient;
  }

  /// Headers standar untuk setiap request.
  static Map<String, String> _buildHeaders({
    Map<String, String>? extraHeaders,
    bool requireAuth = true,
  }) {
    final headers = <String, String>{
      'Content-Type': 'application/json',
      'Accept': 'application/json',
    };

    if (requireAuth &&
        AuthSession.token != null &&
        AuthSession.token!.isNotEmpty) {
      headers['Authorization'] = 'Bearer ${AuthSession.token}';
    }

    if (extraHeaders != null) {
      headers.addAll(extraHeaders);
    }

    return headers;
  }

  /// Request GET dengan query parameters dan autentikasi opsional.
  static Future<dynamic> get(
    String url, {
    Map<String, String>? headers,
    Map<String, String>? queryParameters,
    bool requireAuth = true,
  }) async {
    try {
      final uri = Uri.parse(url).replace(queryParameters: queryParameters);

      final response = await _client
          .get(
            uri,
            headers: _buildHeaders(
              extraHeaders: headers,
              requireAuth: requireAuth,
            ),
          )
          .timeout(ApiConstants.timeoutDuration);

      return await _handleResponse(response, requireAuth: requireAuth);
    } on SocketException catch (e) {
      throw NetworkFailure('Gagal terhubung ke server backend: ${e.message}');
    } on TimeoutException {
      throw const NetworkFailure(
        'Koneksi ke backend server waktu habis (timeout)',
      );
    } on FormatException catch (e) {
      throw ValidationFailure('Format URL API tidak valid: ${e.message}');
    } on http.ClientException catch (e) {
      throw NetworkFailure('Kesalahan koneksi HTTP: ${e.message}');
    }
  }

  /// Request POST dengan payload JSON dan timeout guard.
  static Future<dynamic> post(
    String url, {
    Map<String, dynamic>? body,
    Map<String, String>? headers,
    bool requireAuth = true,
  }) async {
    try {
      final response = await _client
          .post(
            Uri.parse(url),
            headers: _buildHeaders(
              extraHeaders: headers,
              requireAuth: requireAuth,
            ),
            body: body != null ? jsonEncode(body) : null,
          )
          .timeout(ApiConstants.timeoutDuration);

      return await _handleResponse(response, requireAuth: requireAuth);
    } on SocketException catch (e) {
      throw NetworkFailure('Gagal terhubung ke server backend: ${e.message}');
    } on TimeoutException {
      throw const NetworkFailure(
        'Koneksi ke backend server waktu habis (timeout)',
      );
    } on FormatException catch (e) {
      throw ValidationFailure('Format URL API tidak valid: ${e.message}');
    } on http.ClientException catch (e) {
      throw NetworkFailure('Kesalahan koneksi HTTP: ${e.message}');
    }
  }

  /// Request PUT dengan payload JSON dan timeout guard.
  static Future<dynamic> put(
    String url, {
    Map<String, dynamic>? body,
    Map<String, String>? headers,
    bool requireAuth = true,
  }) async {
    try {
      final response = await _client
          .put(
            Uri.parse(url),
            headers: _buildHeaders(
              extraHeaders: headers,
              requireAuth: requireAuth,
            ),
            body: body != null ? jsonEncode(body) : null,
          )
          .timeout(ApiConstants.timeoutDuration);

      return await _handleResponse(response, requireAuth: requireAuth);
    } on SocketException catch (e) {
      throw NetworkFailure('Gagal terhubung ke server backend: ${e.message}');
    } on TimeoutException {
      throw const NetworkFailure(
        'Koneksi ke backend server waktu habis (timeout)',
      );
    } on FormatException catch (e) {
      throw ValidationFailure('Format URL API tidak valid: ${e.message}');
    } on http.ClientException catch (e) {
      throw NetworkFailure('Kesalahan koneksi HTTP: ${e.message}');
    }
  }

  /// Request PATCH dengan payload JSON dan timeout guard.
  static Future<dynamic> patch(
    String url, {
    Map<String, dynamic>? body,
    Map<String, String>? headers,
    bool requireAuth = true,
  }) async {
    try {
      final response = await _client
          .patch(
            Uri.parse(url),
            headers: _buildHeaders(
              extraHeaders: headers,
              requireAuth: requireAuth,
            ),
            body: body != null ? jsonEncode(body) : null,
          )
          .timeout(ApiConstants.timeoutDuration);

      return await _handleResponse(response, requireAuth: requireAuth);
    } on SocketException catch (e) {
      throw NetworkFailure('Gagal terhubung ke server backend: ${e.message}');
    } on TimeoutException {
      throw const NetworkFailure(
        'Koneksi ke backend server waktu habis (timeout)',
      );
    } on FormatException catch (e) {
      throw ValidationFailure('Format URL API tidak valid: ${e.message}');
    } on http.ClientException catch (e) {
      throw NetworkFailure('Kesalahan koneksi HTTP: ${e.message}');
    }
  }

  /// Memeriksa kesehatan server backend Flask.
  static Future<Map<String, dynamic>> checkHealth() async {
    final result = await get(ApiConstants.healthCheckUrl, requireAuth: false);

    if (result is Map<String, dynamic>) {
      return result;
    }

    if (result is Map) {
      return Map<String, dynamic>.from(result);
    }

    throw const ServerFailure('Respon healthcheck tidak valid dari server');
  }

  /// Pemrosesan response HTTP dan penanganan error REST API.
  static Future<dynamic> _handleResponse(
    http.Response response, {
    required bool requireAuth,
  }) async {
    dynamic decoded;

    try {
      decoded = jsonDecode(response.body);
    } catch (_) {
      decoded = null;
    }

    final message = (decoded is Map && decoded['message'] != null)
        ? decoded['message'].toString()
        : 'Status respon HTTP: ${response.statusCode}';

    if (response.statusCode >= 200 && response.statusCode < 300) {
      if (decoded == null) {
        throw const ServerFailure(
          'Server mengembalikan respon non-JSON. Periksa URL API backend.',
        );
      }

      return decoded;
    }

    if (response.statusCode == 400 || response.statusCode == 422) {
      final details =
          (decoded is Map &&
              decoded['details'] is List &&
              (decoded['details'] as List).isNotEmpty)
          ? (decoded['details'] as List).join(', ')
          : message;

      throw ValidationFailure(details);
    }

    if (response.statusCode == 401) {
      if (requireAuth && !_isHandlingUnauthorized) {
        _isHandlingUnauthorized = true;

        try {
          await AuthSession.clearLocalSession();
        } catch (_) {
          // Tetap lempar AuthFailure meskipun penghapusan storage gagal.
        } finally {
          _isHandlingUnauthorized = false;
        }

        try {
          onUnauthorized?.call();
        } catch (_) {}
      }

      throw AuthFailure(message);
    }

    if (response.statusCode == 403) {
      throw AuthFailure(message);
    }

    if (response.statusCode == 404) {
      throw ServerFailure(
        decoded is Map && decoded['message'] != null
            ? message
            : 'Endpoint API tidak ditemukan (404). Periksa URL server backend.',
      );
    }

    if (response.statusCode == 409) {
      throw ValidationFailure(message);
    }

    throw ServerFailure(message);
  }
}

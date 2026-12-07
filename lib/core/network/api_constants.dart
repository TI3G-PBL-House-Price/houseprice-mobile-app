
/// Konfigurasi URL dan Endpoint API Backend Flask.
class ApiConstants {
  ApiConstants._();

  /// URL Production Backend API.
  static const String productionBaseUrl = 'https://api.houseprice.me';

  /// Override URL melalui --dart-define=API_BASE_URL=http://...
  static const String _envBaseUrl = String.fromEnvironment('API_BASE_URL');

  /// URL default backend server.
  static String get defaultBaseUrl {
    if (_envBaseUrl.trim().isNotEmpty) {
      return normalizeBaseUrl(_envBaseUrl);
    }

    return productionBaseUrl;
  }

  /// Base URL aktif.
  static String baseUrl = defaultBaseUrl;

  /// Menormalkan URL agar bebas trailing slash atau suffix /api/v1.
  static String normalizeBaseUrl(String rawUrl) {
    var url = rawUrl.trim();

    while (url.endsWith('/')) {
      url = url.substring(0, url.length - 1);
    }

    if (url.endsWith('/api/v1')) {
      url = url.substring(0, url.length - '/api/v1'.length);
    }

    while (url.endsWith('/')) {
      url = url.substring(0, url.length - 1);
    }

    return url;
  }

  /// Timeout request HTTP.
  static const Duration timeoutDuration = Duration(seconds: 30);

  // ── Auth Endpoints ─────────────────────────────────────────────────

  static String get loginUrl => '$baseUrl/api/v1/auth/login';
  static String get registerUrl => '$baseUrl/api/v1/auth/register';
  static String get profileUrl => '$baseUrl/api/v1/auth/me';
  static String get updateProfileUrl => '$baseUrl/api/v1/auth/profile';
  static String get fcmTokenUrl => '$baseUrl/api/v1/auth/fcm-token';
  static String get logoutUrl => '$baseUrl/api/v1/auth/logout';

  // ── Notification Endpoints ─────────────────────────────────────────

  static String get notificationsUrl =>
      '$baseUrl/api/v1/notifications';
  static String markNotificationReadUrl(String id) =>
      '$notificationsUrl/$id/read';
  static String get markAllNotificationsReadUrl =>
      '$notificationsUrl/read-all';

  // ── Market & Master Location Endpoints ─────────────────────────────

  static String get locationsUrl => '$baseUrl/api/v1/locations';
  static String get marketStatsUrl => '$baseUrl/api/v1/market-statistics';

  // ── Machine Learning Prediction Endpoints ─────────────────────────

  static String get predictUrl => '$baseUrl/api/v1/predict';
  static String get predictHistoryUrl => '$baseUrl/api/v1/predict/history';

  // ── Health Check ───────────────────────────────────────────────────

  static String get healthCheckUrl => '$baseUrl/health';
}

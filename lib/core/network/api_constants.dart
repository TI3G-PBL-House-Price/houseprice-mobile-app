/// Konfigurasi URL dan Endpoint API Backend Flask (FR-MOB-02 / ML Model v2 NJOP Integration).
class ApiConstants {
  ApiConstants._();

  /// URL Production Backend API yang telah di-deploy.
  static const String productionBaseUrl = 'https://api.houseprice.me';

  /// Opsional: Override URL saat build/run via `--dart-define=API_BASE_URL=http://...`
  static const String _envBaseUrl = String.fromEnvironment('API_BASE_URL');

  /// URL default backend server.
  /// Menggunakan server produksi `https://api.houseprice.me` kecuali di-override via `--dart-define=API_BASE_URL`.
  static String get defaultBaseUrl {
    if (_envBaseUrl.trim().isNotEmpty) {
      return normalizeBaseUrl(_envBaseUrl);
    }
    return productionBaseUrl;
  }

  /// Base URL aktif
  static String baseUrl = defaultBaseUrl;

  /// Menormalkan input URL agar bebas trailing slash atau suffix `/api/v1`.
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

  /// Timeout durasi permintaan HTTP (30 detik untuk antisipasi latensi jaringan / cold start)
  static const Duration timeoutDuration = Duration(seconds: 30);

  // ── Auth Endpoints ─────────────────────────────────────────────────────────
  static String get loginUrl => '$baseUrl/api/v1/auth/login';
  static String get registerUrl => '$baseUrl/api/v1/auth/register';
  static String get profileUrl => '$baseUrl/api/v1/auth/me';
  static String get updateProfileUrl => '$baseUrl/api/v1/auth/profile';
  static String get logoutUrl => '$baseUrl/api/v1/auth/logout';

  // ── Market & Master Location Endpoints ─────────────────────────────────────
  static String get locationsUrl => '$baseUrl/api/v1/locations';
  static String get marketStatsUrl => '$baseUrl/api/v1/market-statistics';

  // ── Machine Learning Prediction Endpoints ──────────────────────────────────
  static String get predictUrl => '$baseUrl/api/v1/predict';
  static String get predictHistoryUrl => '$baseUrl/api/v1/predict/history';
  static String get healthCheckUrl => '$baseUrl/health';
}

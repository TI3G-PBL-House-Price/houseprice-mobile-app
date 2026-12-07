
import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../../../core/session/auth_session.dart';
import 'history_record.dart';

/// Penyimpanan riwayat lokal yang dipisahkan berdasarkan akun.
class HistoryStorage {
  HistoryStorage._();

  static const String _keyPrefix = 'history_records_v1_';

  /// Identitas akun aktif (null jika belum masuk).
  static String? get _accountId {
    final userId = AuthSession.currentUserId?.trim();
    if (userId != null && userId.isNotEmpty) {
      return userId;
    }

    final email = AuthSession.currentUserEmail?.trim().toLowerCase();
    if (email != null && email.isNotEmpty) {
      return email;
    }

    if (AuthSession.isLoggedIn && AuthSession.isTestMode) {
      return 'test_user';
    }

    return null;
  }

  static String? get _key {
    final accountId = _accountId;
    return accountId == null ? null : '$_keyPrefix$accountId';
  }

  /// Riwayat akun yang sedang aktif.
  static final List<HistoryRecord> records = [];

  static final List<HistoryRecord> _pending = [];

  static String? _loadedAccountKey;
  static String? _loadingAccountKey;
  static Future<void>? _loading;

  /// Memuat riwayat milik akun aktif.
  static Future<void> load() async {
    final accountKey = _key;
    if (accountKey == null) {
      clearMemory();
      return;
    }

    if (_loadedAccountKey == accountKey) {
      return;
    }

    if (_loadingAccountKey == accountKey && _loading != null) {
      await _loading;
      return;
    }

    // Jangan gunakan data akun sebelumnya.
    records.clear();
    _pending.clear();
    _loadedAccountKey = null;

    _loadingAccountKey = accountKey;

    final future = _doLoad(accountKey);
    _loading = future;

    await future;
  }

  static Future<void> _doLoad(String accountKey) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(accountKey);

      final stored = <HistoryRecord>[];

      if (raw != null) {
        try {
          final decoded = jsonDecode(raw) as List<dynamic>;

          for (final item in decoded) {
            try {
              stored.add(
                HistoryRecord.fromJson(
                  Map<String, dynamic>.from(item as Map),
                ),
              );
            } catch (_) {
              // Lewati catatan yang formatnya rusak.
            }
          }
        } catch (_) {
          // Format penyimpanan tidak valid.
        }
      }

      // Akun mungkin berubah selama proses pemuatan.
      if (_key != accountKey) return;

      final hadPending = _pending.isNotEmpty;

      records
        ..clear()
        ..addAll(_pending)
        ..addAll(stored);

      _pending.clear();
      _loadedAccountKey = accountKey;

      if (hadPending) {
        await _persistFor(accountKey);
      }
    } catch (_) {
      // Gagal membaca penyimpanan. Pemuatan dapat dicoba kembali.
    } finally {
      if (_loadingAccountKey == accountKey) {
        _loadingAccountKey = null;
        _loading = null;
      }
    }
  }

  /// Menambahkan riwayat ke akun aktif.
  static Future<void> add(HistoryRecord record) async {
    final accountKey = _key;
    if (accountKey == null) return;

    await load();

    if (_key != accountKey) return;

    records.insert(0, record);
    await _persistFor(accountKey);
  }

  /// Mengganti seluruh catatan prediksi dengan hasil sinkronisasi cloud
  /// sambil mempertahankan catatan KPR lokal akun aktif.
  static Future<void> replacePredictionRecords(
    List<HistoryRecord> remotePredictions,
  ) async {
    final accountKey = _key;
    if (accountKey == null) return;

    await load();

    if (_key != accountKey) return;

    final keptKprRecords =
        records.where((record) => !record.isPrediction).toList();

    final merged = <HistoryRecord>[
      ...remotePredictions,
      ...keptKprRecords,
    ]..sort((a, b) => b.date.compareTo(a.date));

    records
      ..clear()
      ..addAll(merged);

    await _persistFor(accountKey);
  }

  /// Menghapus satu catatan milik akun aktif.
  static Future<void> remove(HistoryRecord record) async {
    final accountKey = _key;
    if (accountKey == null) return;

    await load();

    if (_key != accountKey) return;

    records.remove(record);
    await _persistFor(accountKey);
  }

  /// Menghapus seluruh riwayat akun aktif.
  static Future<void> reset() async {
    final accountKey = _key;
    if (accountKey == null) {
      clearMemory();
      return;
    }

    await load();

    if (_key != accountKey) return;

    records.clear();
    _pending.clear();

    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(accountKey);
    } catch (_) {
      // Data memori tetap kosong selama aplikasi berjalan.
    }
  }

  /// Menyimpan daftar riwayat akun tertentu.
  static Future<void> _persistFor(String accountKey) async {
    if (_key != accountKey) return;

    try {
      final prefs = await SharedPreferences.getInstance();

      if (_key != accountKey) return;

      final data = records.map((record) => record.toJson()).toList();

      await prefs.setString(
        accountKey,
        jsonEncode(data),
      );
    } catch (_) {
      // Data tetap tersedia di memori selama aplikasi berjalan.
    }
  }

      /// Membersihkan cache riwayat dari memori tanpa menghapus data permanen.
    static void clearMemory() {
      records.clear();
      _pending.clear();

      _loadedAccountKey = null;
      _loadingAccountKey = null;
      _loading = null;
    }
}


import 'package:houseprice_mobile_app/core/network/api_client.dart';
import 'package:houseprice_mobile_app/core/network/api_constants.dart';
import 'package:houseprice_mobile_app/core/session/auth_session.dart';
import 'package:houseprice_mobile_app/features/profile/domain/user_profile.dart';

class ProfileService {
  ProfileService._();

  /// Mengambil profil pengguna aktif dari backend.
  static Future<UserProfile> getProfile() async {
    final response = await ApiClient.get(
      ApiConstants.profileUrl,
      requireAuth: true,
    );

    if (response is! Map || response['status'] != 'success') {
      throw Exception(
        response is Map
            ? response['message']?.toString() ?? 'Gagal mengambil profil.'
            : 'Format respons profil tidak valid.',
      );
    }

    final data = response['data'];

    if (data is! Map) {
      throw Exception('Data profil tidak ditemukan.');
    }

    final profile = UserProfile.fromJson(
      Map<String, dynamic>.from(data),
    );

    _updateSessionCache(profile);

    return profile;
  }

  /// Memperbarui nama, nomor HP, dan password pengguna.
  static Future<UserProfile> updateProfile({
    required String fullName,
    required String phoneNumber,
    String? currentPassword,
    String? newPassword,
  }) async {
    await ApiClient.put(
      ApiConstants.updateProfileUrl,
      body: {
        'full_name': fullName.trim(),
        'phone_number': phoneNumber.trim(),
        if (currentPassword != null && currentPassword.isNotEmpty)
          'current_password': currentPassword,
        if (newPassword != null && newPassword.isNotEmpty)
          'new_password': newPassword,
      },
      requireAuth: true,
    );

    // Ambil ulang data dari server agar menggunakan profil terbaru.
    return getProfile();
  }

  /// Menyamakan cache profil lokal dengan data backend.
  static void _updateSessionCache(UserProfile profile) {
    AuthSession.currentUserId = profile.id;
    AuthSession.currentUserName = profile.fullName;
    AuthSession.currentUserEmail = profile.email;
    AuthSession.currentUserPhone = profile.phoneNumber;
  }
}

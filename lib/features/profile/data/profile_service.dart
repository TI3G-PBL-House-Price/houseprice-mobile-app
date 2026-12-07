
import 'package:houseprice_mobile_app/core/network/api_client.dart';
import 'package:houseprice_mobile_app/core/network/api_constants.dart';
import 'package:houseprice_mobile_app/core/session/auth_session.dart';
import 'package:houseprice_mobile_app/features/profile/domain/user_profile.dart';

/// Hasil pembaruan profil dari backend beserta status apakah kata sandi ikut diubah.
class ProfileUpdateResult {
  final UserProfile profile;
  final bool passwordChanged;

  const ProfileUpdateResult({
    required this.profile,
    required this.passwordChanged,
  });
}

class ProfileService {
  ProfileService._();

  /// Mengambil profil pengguna aktif dari backend.
  static Future<UserProfile> getProfile() async {
    if (AuthSession.isTestMode ||
        (AuthSession.token != null && AuthSession.token!.startsWith('mock_'))) {
      return UserProfile(
        id: AuthSession.currentUserId ?? 'test',
        fullName: AuthSession.currentUserName ?? 'Pengguna',
        email: AuthSession.currentUserEmail ?? 'test@houseprice.id',
        phoneNumber: AuthSession.currentUserPhone,
        isActive: true,
      );
    }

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

    await AuthSession.updateLocalProfileCache(
      fullName: profile.fullName,
      phoneNumber: profile.phoneNumber,
      userId: profile.id,
      email: profile.email,
    );

    return profile;
  }

  /// Memperbarui nama, nomor HP, dan password pengguna langsung dari respons PUT.
  /// Tidak memanggil getProfile() ulang karena perubahan password mencabut JWT aktif (BE-08).
  static Future<ProfileUpdateResult> updateProfile({
    required String fullName,
    required String phoneNumber,
    String? currentPassword,
    String? newPassword,
  }) async {
    final trimmedNewPassword = newPassword?.trim() ?? '';
    final passwordChanged = trimmedNewPassword.isNotEmpty;

    final response = await ApiClient.put(
      ApiConstants.updateProfileUrl,
      body: {
        'full_name': fullName.trim(),
        'phone_number': phoneNumber.trim(),
        if (currentPassword != null && currentPassword.isNotEmpty)
          'current_password': currentPassword,
        if (passwordChanged) 'new_password': trimmedNewPassword,
      },
      requireAuth: true,
    );

    if (response is! Map || response['status'] != 'success') {
      throw Exception(
        response is Map
            ? response['message']?.toString() ?? 'Gagal memperbarui profil.'
            : 'Format respons profil tidak valid.',
      );
    }

    final data = response['data'];
    if (data is! Map) {
      throw Exception('Data profil terbaru tidak ditemukan.');
    }

    final updated = UserProfile.fromJson(
      Map<String, dynamic>.from(data),
    );

    if (!passwordChanged) {
      await AuthSession.updateLocalProfileCache(
        fullName: updated.fullName,
        phoneNumber: updated.phoneNumber,
        userId: updated.id,
        email: updated.email,
      );
    }

    return ProfileUpdateResult(
      profile: updated,
      passwordChanged: passwordChanged,
    );
  }
}

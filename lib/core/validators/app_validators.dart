class AppValidators {
  AppValidators._();

  static final RegExp _emailRegex = RegExp(
    r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$',
  );

  static final RegExp _phoneRegex = RegExp(
    r'^(08[0-9]{8,13}|\+628[0-9]{8,12})$',
  );

  static String? validateEmail(String? value) {
    final email = value?.trim() ?? '';

    if (email.isEmpty) {
      return 'Email tidak boleh kosong';
    }

    if (!_emailRegex.hasMatch(email)) {
      return 'Format alamat email tidak valid';
    }

    return null;
  }

  static String? validatePhone(String? value) {
    final phone = value?.trim() ?? '';

    if (phone.isEmpty) return null;

    if (!_phoneRegex.hasMatch(phone)) {
      return 'Format nomor HP harus diawali 08 atau +62';
    }

    return null;
  }
}
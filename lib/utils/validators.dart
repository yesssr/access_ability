// FILE: lib/utils/validators.dart
// PURPOSE: Provide shared form validation helpers.

class AppValidators {
  AppValidators._();

  static String? requiredText(String? value, {String field = 'Field'}) {
    if (value == null || value.trim().isEmpty) {
      return '$field wajib diisi';
    }
    return null;
  }

  static String? email(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Email wajib diisi';
    }
    final regex = RegExp(r'^\S+@\S+\.\S+$');
    if (!regex.hasMatch(value.trim())) {
      return 'Format email tidak valid';
    }
    return null;
  }

  static String? password(String? value) {
    if (value == null || value.isEmpty) {
      return 'Password wajib diisi';
    }
    if (value.length < 8) {
      return 'Password minimal 8 karakter';
    }
    if (value.length > 72) {
      return 'Password maksimal 72 karakter';
    }
    return null;
  }
}

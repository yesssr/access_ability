// Tujuan: Menentukan konfigurasi environment yang dipakai mobile app, termasuk base URL API dan client ID untuk integrasi Google Sign-In.
// Caller: ApiClient, AuthService, dan service lain yang butuh konfigurasi runtime.
// Dependensi: flutter_dotenv, flutter foundation platform helpers.
// Main Functions: EnvConfig.apiBaseUrl, EnvConfig.googleWebClientId, EnvConfig.googleIosClientId.
// Side Effects: Tidak ada; hanya memilih nilai konfigurasi runtime yang tepat.

import 'package:flutter/foundation.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

class EnvConfig {
  EnvConfig._();

  static String get apiBaseUrl {
    final rawValue = dotenv.env['API_BASE_URL']?.trim();
    final value = (rawValue == null || rawValue.isEmpty)
        ? 'https://access-ability.vercel.app'
        : rawValue;

    if (!kIsWeb &&
        defaultTargetPlatform == TargetPlatform.android &&
        value.contains('://localhost')) {
      return value.replaceFirst('://localhost', '://10.0.2.2');
    }
    return value;
  }

  static String get googleWebClientId {
    return dotenv.env['GOOGLE_WEB_CLIENT_ID']?.trim() ?? '';
  }

  static String? get googleIosClientId {
    final value = dotenv.env['GOOGLE_IOS_CLIENT_ID']?.trim();
    if (value == null || value.isEmpty) {
      return null;
    }
    return value;
  }
}

// Tujuan: Menentukan base URL API yang dipakai mobile app, termasuk normalisasi localhost agar sesuai emulator Android saat development.
// Caller: ApiClient saat membangun Dio BaseOptions.
// Dependensi: flutter_dotenv, flutter foundation platform helpers.
// Main Functions: EnvConfig.apiBaseUrl.
// Side Effects: Tidak ada; hanya memilih URL backend yang tepat untuk runtime aktif.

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
}

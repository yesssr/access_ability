// FILE: lib/utils/constants.dart
// PURPOSE: Store app-wide constants used across features.

class AppConstants {
  AppConstants._();

  static const String appName = 'ACCESS-ABILITY';
  static const int connectTimeoutMs = 20000;
  static const int receiveTimeoutMs = 20000;
  static const Duration providerCacheTtl = Duration(minutes: 20);
  static const Duration bookingCacheTtl = Duration(minutes: 5);
}

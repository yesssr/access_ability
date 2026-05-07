// FILE: lib/storage/secure_storage.dart
// PURPOSE: Encapsulate secure token persistence operations.

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class AppSecureStorage {
  AppSecureStorage() : _storage = const FlutterSecureStorage();

  final FlutterSecureStorage _storage;
  static const String accessTokenKey = 'accessToken';

  Future<void> saveToken(String token) =>
      _storage.write(key: accessTokenKey, value: token);

  Future<String?> getToken() => _storage.read(key: accessTokenKey);

  Future<void> clearToken() => _storage.delete(key: accessTokenKey);
}

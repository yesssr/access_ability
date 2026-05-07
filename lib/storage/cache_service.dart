// FILE: lib/storage/cache_service.dart
// PURPOSE: Persist lightweight API cache payloads with TTL metadata.

import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

class CacheService {
  Future<void> write({
    required String key,
    required Map<String, dynamic> value,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(key, jsonEncode(value));
  }

  Future<Map<String, dynamic>?> read(String key) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(key);
    if (raw == null) return null;
    final decoded = jsonDecode(raw);
    if (decoded is Map<String, dynamic>) {
      return decoded;
    }
    return null;
  }

  Future<void> clearByPrefix(String prefix) async {
    final prefs = await SharedPreferences.getInstance();
    final keys = prefs.getKeys().where((k) => k.startsWith(prefix));
    for (final key in keys) {
      await prefs.remove(key);
    }
  }

  Future<void> delete(String key) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(key);
  }
}

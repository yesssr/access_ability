// Tujuan: Koordinasi auth service dengan secure/local storage dan parsing error backend.
// Caller: AuthProvider dan UserProfileScreen.
// Dependensi: AuthService, AppSecureStorage, Dio error payload.
// Main Functions: login, loginWithGoogleMobile, registerUser, registerProvider, updateCurrentUser, logout, parseError/parseFieldErrors.
// Side Effects: Simpan/hapus token secure storage dan user/provider SharedPreferences; registrasi provider tidak lagi mengaktifkan sesi login otomatis dan memetakan error field backend ke UI form.

import 'dart:io';

import 'package:dio/dio.dart';

import '../models/user.dart';
import '../services/auth_service.dart';
import '../storage/secure_storage.dart';

class AuthRepository {
  AuthRepository(this._service, this._secureStorage);

  final AuthService _service;
  final AppSecureStorage _secureStorage;

  Future<User?> loadCurrentUser() => _service.loadUser();

  Future<String?> loadToken() => _secureStorage.getToken();

  Future<User> login(String email, String password) async {
    final result = await _service.login(email: email, password: password);
    await _secureStorage.saveToken(result.token);
    await _service.saveUser(result.user);
    return result.user;
  }

  Future<User> loginWithGoogleMobile() async {
    final result = await _service.loginWithGoogleMobile();
    await _secureStorage.saveToken(result.token);
    await _service.saveUser(result.user);
    return result.user;
  }

  Future<User> registerUser({
    required String fullName,
    required String email,
    required String password,
    String? phoneNumber,
  }) async {
    final result = await _service.registerUser(
      fullName: fullName,
      email: email,
      password: password,
      phoneNumber: phoneNumber,
    );
    await _secureStorage.saveToken(result.token);
    await _service.saveUser(result.user);
    return result.user;
  }

  Future<void> registerProvider({
    required String fullName,
    required String email,
    required String password,
    String? phoneNumber,
    required String provinceId,
    required String provinceName,
    required String regencyId,
    required String regencyName,
    required String baseLocationCity,
    required num pricePerHour,
    String? yearsExperience,
    String? bio,
    required List<int> providerSpecializationIds,
    required File profileImage,
    required File certificateFile,
    void Function(int sentBytes, int totalBytes)? onSendProgress,
  }) async {
    await _service.registerProvider(
      fullName: fullName,
      email: email,
      password: password,
      phoneNumber: phoneNumber,
      provinceId: provinceId,
      provinceName: provinceName,
      regencyId: regencyId,
      regencyName: regencyName,
      baseLocationCity: baseLocationCity,
      pricePerHour: pricePerHour,
      yearsExperience: yearsExperience,
      bio: bio,
      providerSpecializationIds: providerSpecializationIds,
      profileImage: profileImage,
      certificateFile: certificateFile,
      onSendProgress: onSendProgress,
    );
  }

  Future<String> getGoogleAuthUrl() => _service.getGoogleAuthUrl();

  Future<User> updateCurrentUser({
    String? fullName,
    String? phoneNumber,
    File? profileImage,
  }) async {
    final user = await _service.updateCurrentUser(
      fullName: fullName,
      phoneNumber: phoneNumber,
      profileImage: profileImage,
    );
    await _service.saveUser(user);
    return user;
  }

  String parseError(Object error) => _service.parseDioError(error);

  Map<String, String> parseFieldErrors(Object error) {
    final result = <String, String>{};
    if (error is! DioException) return result;

    final responseData = error.response?.data;
    if (responseData is Map<String, dynamic>) {
      final errors = responseData['errors'];
      if (errors is List) {
        for (final item in errors) {
          if (item is Map<String, dynamic>) {
            final field = (item['field'] ?? item['path'] ?? '')
                .toString()
                .trim()
                .replaceAll('[]', '');
            final message = (item['message'] ?? item['msg'] ?? '')
                .toString()
                .trim();
            if (field.isNotEmpty && message.isNotEmpty) {
              result[field] = message;
            }
          }
        }
      }
    }
    return result;
  }

  Future<void> logout() async {
    await _secureStorage.clearToken();
    await _service.clearUser();
    await _service.clearProviderProfile();
  }
}

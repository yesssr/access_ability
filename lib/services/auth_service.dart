// Tujuan: Adapter auth/profile user dan persistence token/user/provider lokal.
// Caller: AuthRepository.
// Dependensi: ApiClient, SharedPreferences, Dio multipart, Google Sign-In SDK, EnvConfig, User/ProviderProfile model.
// Main Functions: login, loginWithGoogleMobile, registerUser, registerProvider, getGoogleAuthUrl, updateCurrentUser, save/load/clear user.
// Side Effects: HTTP auth/profile, native Google Sign-In lalu POST idToken ke backend mobile OAuth endpoint, multipart upload registrasi provider dengan kontrak field yang disamakan ke payload web aktif dan menghindari field kosong yang ditolak validator backend, read/write SharedPreferences.

import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../config/env_config.dart';
import '../models/provider.dart';
import '../models/user.dart';
import 'api_client.dart';

class AuthService {
  AuthService(this._apiClient);

  final ApiClient _apiClient;
  final GoogleSignIn _googleSignIn = GoogleSignIn.instance;
  bool _googleSignInInitialized = false;

  void _debugLog(String message) {
    if (kDebugMode) {
      debugPrint('[AuthService] $message');
    }
  }

  String _toFriendlyBackendMessage(String rawMessage) {
    final normalized = rawMessage.trim();
    switch (normalized) {
      case 'Email is already registered':
        return 'Email ini sudah digunakan. Coba masuk atau pakai email lain.';
      case 'Invalid email or password':
        return 'Email atau password tidak sesuai.';
      case 'Account is inactive':
        return 'Akun ini sedang tidak aktif.';
      case 'Email already registered with password. Please login with password or use different email.':
        return 'Email Google ini sudah terdaftar dengan password. Silakan masuk dengan email dan password.';
      default:
        return normalized;
    }
  }

  String _friendlyGoogleSignInError(Object error) {
    if (error is GoogleSignInException) {
      return switch (error.code) {
        GoogleSignInExceptionCode.canceled => 'Login Google dibatalkan.',
        _ => error.description == null || error.description!.trim().isEmpty
            ? 'Login Google gagal. Coba lagi.'
            : 'Login Google gagal: ${error.description}',
      };
    }
    return error.toString();
  }

  String _describeMultipart(FormData formData) {
    final fields = formData.fields
        .map((entry) => '${entry.key}=${entry.value}')
        .join(', ');
    final files = formData.files
        .map(
          (entry) =>
              '${entry.key}=${entry.value.filename ?? 'unknown'}(${entry.value.contentType ?? 'no-content-type'})',
        )
        .join(', ');
    return 'fields=[$fields], files=[$files]';
  }

  Future<({String token, User user})> login({
    required String email,
    required String password,
  }) async {
    final response = await _apiClient.dio.post(
      '/api/v1/auth/login',
      data: {'email': email, 'password': password},
    );

    final data = response.data['data'] as Map<String, dynamic>;
    final token = (data['token'] ?? '').toString();
    final user = User.fromJson(data['user'] as Map<String, dynamic>);
    return (token: token, user: user);
  }

  Future<void> _ensureGoogleSignInInitialized() async {
    if (_googleSignInInitialized) {
      return;
    }

    final serverClientId = EnvConfig.googleWebClientId;
    if (serverClientId.isEmpty) {
      throw Exception(
        'GOOGLE_WEB_CLIENT_ID belum diatur di .env aplikasi mobile.',
      );
    }

    String? clientId;
    if (!kIsWeb &&
        (defaultTargetPlatform == TargetPlatform.iOS ||
            defaultTargetPlatform == TargetPlatform.macOS)) {
      clientId = EnvConfig.googleIosClientId;
      if (clientId == null || clientId.isEmpty) {
        throw Exception(
          'GOOGLE_IOS_CLIENT_ID belum diatur. Google Sign-In native iOS belum siap.',
        );
      }
    }

    await _googleSignIn.initialize(
      clientId: clientId,
      serverClientId: serverClientId,
    );
    _googleSignInInitialized = true;
  }

  Future<({String token, User user})> loginWithGoogleMobile() async {
    await _ensureGoogleSignInInitialized();

    if (!_googleSignIn.supportsAuthenticate()) {
      _debugLog(
        'loginWithGoogleMobile unsupported -> platform=$defaultTargetPlatform, kIsWeb=$kIsWeb',
      );
      throw Exception(
        'Google Sign-In native belum didukung pada perangkat ini.',
      );
    }

    late final GoogleSignInAccount account;
    try {
      account = await _googleSignIn.authenticate();
    } catch (error) {
      _debugLog('loginWithGoogleMobile GoogleSignIn error -> $error');
      throw Exception(_friendlyGoogleSignInError(error));
    }

    final idToken = account.authentication.idToken;
    if (idToken == null || idToken.isEmpty) {
      _debugLog(
        'loginWithGoogleMobile missing idToken -> email=${account.email}, displayName=${account.displayName}',
      );
      throw Exception('Google tidak mengembalikan ID token yang valid.');
    }

    _debugLog(
      'loginWithGoogleMobile request -> baseUrl=${_apiClient.dio.options.baseUrl}, '
      'endpoint=/api/v1/auth/google/mobile, email=${account.email}, '
      'idTokenPrefix=${idToken.substring(0, idToken.length > 24 ? 24 : idToken.length)}...',
    );

    late final Response<dynamic> response;
    try {
      response = await _apiClient.dio.post(
        '/api/v1/auth/google/mobile',
        data: {'idToken': idToken},
      );
    } on DioException catch (error) {
      _debugLog(
        'loginWithGoogleMobile DioException -> status=${error.response?.statusCode}, '
        'data=${error.response?.data}, message=${error.message}',
      );
      rethrow;
    } catch (error) {
      _debugLog('loginWithGoogleMobile unexpected error -> $error');
      rethrow;
    }

    _debugLog(
      'loginWithGoogleMobile response -> status=${response.statusCode}, data=${response.data}',
    );

    final payload = response.data;
    if (payload is! Map<String, dynamic>) {
      _debugLog(
        'loginWithGoogleMobile invalid payload type -> runtimeType=${payload.runtimeType}',
      );
      throw DioException(
        requestOptions: response.requestOptions,
        response: response,
        message: 'Respons login Google tidak valid',
      );
    }

    final data = payload['data'];
    if (payload['success'] != true || data is! Map<String, dynamic>) {
      throw DioException(
        requestOptions: response.requestOptions,
        response: response,
        message: (payload['message'] ?? 'Login Google tidak berhasil')
            .toString(),
      );
    }

    final token = (data['token'] ?? '').toString();
    final userJson = data['user'];
    if (token.isEmpty || userJson is! Map<String, dynamic>) {
      _debugLog(
        'loginWithGoogleMobile incomplete response -> tokenEmpty=${token.isEmpty}, '
        'userJsonType=${userJson.runtimeType}',
      );
      throw DioException(
        requestOptions: response.requestOptions,
        response: response,
        message: 'Data login Google dari backend belum lengkap',
      );
    }

    return (token: token, user: User.fromJson(userJson));
  }

  Future<({String token, User user})> registerUser({
    required String fullName,
    required String email,
    required String password,
    String? phoneNumber,
  }) async {
    final response = await _apiClient.dio.post(
      '/api/v1/auth/register',
      data: {
        'full_name': fullName,
        'email': email,
        'password': password,
        'phone_number': phoneNumber,
        'role': 'user',
      },
    );

    final data = response.data['data'] as Map<String, dynamic>;
    return (
      token: (data['token'] ?? '').toString(),
      user: User.fromJson(data['user'] as Map<String, dynamic>),
    );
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
    final formData = FormData();
    formData.fields.addAll([
      MapEntry('full_name', fullName),
      MapEntry('email', email),
      MapEntry('password', password),
      MapEntry('role', 'provider'),
      MapEntry('province_id', provinceId),
      MapEntry('province_name', provinceName),
      MapEntry('regency_id', regencyId),
      MapEntry('regency_name', regencyName),
      MapEntry('base_location_city', baseLocationCity),
      MapEntry('price_per_hour', pricePerHour.toString()),
    ]);
    final uniqueSpecializations = providerSpecializationIds.toSet().toList();
    formData.fields.add(
      MapEntry(
        'provider_specialization',
        jsonEncode(uniqueSpecializations.map((id) => id.toString()).toList()),
      ),
    );

    final trimmedPhone = phoneNumber?.trim();
    if (trimmedPhone != null && trimmedPhone.isNotEmpty) {
      formData.fields.add(MapEntry('phone_number', trimmedPhone));
    }

    final trimmedYears = yearsExperience?.trim();
    if (trimmedYears != null && trimmedYears.isNotEmpty) {
      formData.fields.add(MapEntry('years_experience', trimmedYears));
    }

    final trimmedBio = bio?.trim();
    if (trimmedBio != null && trimmedBio.isNotEmpty) {
      formData.fields.add(MapEntry('bio', trimmedBio));
    }

    formData.files.addAll([
      MapEntry(
        'profile_image',
        await MultipartFile.fromFile(
          profileImage.path,
          filename: profileImage.path.split('/').last,
        ),
      ),
      MapEntry(
        'provider_certificate',
        await MultipartFile.fromFile(
          certificateFile.path,
          filename: certificateFile.path.split('/').last,
        ),
      ),
    ]);

    _debugLog(
      'registerProvider request -> baseUrl=${_apiClient.dio.options.baseUrl}, '
      '${_describeMultipart(formData)}',
    );

    late final Response<dynamic> response;
    try {
      response = await _apiClient.dio.post(
        '/api/v1/auth/register',
        data: formData,
        onSendProgress: onSendProgress,
      );
    } on DioException catch (error) {
      _debugLog(
        'registerProvider DioException -> status=${error.response?.statusCode}, '
        'headers=${error.requestOptions.headers}, '
        'data=${error.response?.data}, message=${error.message}',
      );
      rethrow;
    }

    _debugLog(
      'registerProvider response -> status=${response.statusCode}, '
      'headers=${response.requestOptions.headers}, data=${response.data}',
    );
    final payload = response.data;
    if (payload is! Map<String, dynamic>) {
      throw DioException(
        requestOptions: response.requestOptions,
        response: response,
        message: 'Respons registrasi provider tidak valid',
      );
    }

    final success = payload['success'] == true;
    final data = payload['data'];
    final providerProfile = data is Map<String, dynamic>
        ? data['providerProfile']
        : null;

    if (!success || providerProfile is! Map<String, dynamic>) {
      throw DioException(
        requestOptions: response.requestOptions,
        response: response,
        message: (payload['message'] ?? 'Registrasi provider tidak berhasil')
            .toString(),
      );
    }
  }

  Future<String> getGoogleAuthUrl() async {
    final response = await _apiClient.dio.get('/api/v1/auth/google/url');
    final payload = response.data;
    if (payload is Map<String, dynamic>) {
      final data = payload['data'];
      if (data is Map<String, dynamic>) {
        final authUrl = data['authUrl'] ?? data['url'];
        if (authUrl != null && authUrl.toString().trim().isNotEmpty) {
          return authUrl.toString();
        }
      }

      final fallbackUrl = payload['authUrl'] ?? payload['url'];
      if (fallbackUrl != null && fallbackUrl.toString().trim().isNotEmpty) {
        return fallbackUrl.toString();
      }
    }
    throw DioException(
      requestOptions: response.requestOptions,
      response: response,
      message: 'URL login Google tidak tersedia dari backend',
    );
  }

  Future<User> updateCurrentUser({
    String? fullName,
    String? phoneNumber,
    File? profileImage,
  }) async {
    final payload = <String, dynamic>{};
    if (fullName != null) {
      payload['full_name'] = fullName;
    }
    if (phoneNumber != null) {
      payload['phone_number'] = phoneNumber;
    }
    if (profileImage != null) {
      payload['profile_image'] = await MultipartFile.fromFile(
        profileImage.path,
      );
    }
    final formData = FormData.fromMap(payload);

    final response = await _apiClient.dio.patch(
      '/api/v1/users/me',
      data: formData,
      options: Options(contentType: 'multipart/form-data'),
    );
    return User.fromJson(
      response.data['data']?['user'] as Map<String, dynamic>,
    );
  }

  Future<void> saveUser(User user) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('user', jsonEncode(user.toJson()));
  }

  Future<User?> loadUser() async {
    final prefs = await SharedPreferences.getInstance();
    final jsonRaw = prefs.getString('user');
    if (jsonRaw == null) return null;
    final decoded = jsonDecode(jsonRaw);
    if (decoded is Map<String, dynamic>) {
      return User.fromJson(decoded);
    }
    return null;
  }

  Future<void> clearUser() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('user');
  }

  Future<void> saveProviderProfile(ProviderProfile providerProfile) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      'providerProfile',
      jsonEncode({
        'id': providerProfile.id,
        'full_name': providerProfile.fullName,
        'base_location_city': providerProfile.baseLocationCity,
        'price_per_hour': providerProfile.pricePerHour,
        'is_verified': providerProfile.isVerified,
        'bio': providerProfile.bio,
        'years_experience': providerProfile.yearsExperience,
        'profile_image_url': providerProfile.profileImageUrl,
        'avg_rating': providerProfile.avgRating,
        'total_reviews': providerProfile.totalReviews,
        'specializations': providerProfile.specializations
            .map(
              (serviceType) => {
                'id': serviceType.id,
                'name': serviceType.name,
                'code': serviceType.code,
              },
            )
            .toList(),
      }),
    );
  }

  Future<void> clearProviderProfile() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('providerProfile');
  }

  String parseDioError(Object error) {
    if (error is Exception && error is! DioException) {
      final message = error.toString().replaceFirst('Exception: ', '').trim();
      if (message.isNotEmpty) {
        return message;
      }
    }
    if (error is DioException) {
      final data = error.response?.data;
      if (data is Map<String, dynamic>) {
        final message = data['message']?.toString();
        if (message != null && message.isNotEmpty) {
          return _toFriendlyBackendMessage(message);
        }
        final errors = data['errors'];
        if (errors is List && errors.isNotEmpty) {
          final messages = errors
              .whereType<Map<String, dynamic>>()
              .map(
                (item) =>
                    item['message']?.toString().trim() ??
                    item['msg']?.toString().trim() ??
                    '',
              )
              .where((item) => item.isNotEmpty)
              .map(_toFriendlyBackendMessage)
              .toList();
          if (messages.isNotEmpty) {
            return messages.join('\n');
          }
        }
      }
      return error.message ?? 'Terjadi kesalahan jaringan';
    }
    return 'Terjadi kesalahan tidak terduga';
  }
}

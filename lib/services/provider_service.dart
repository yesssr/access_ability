// Tujuan: Adapter HTTP untuk listing/detail provider, lokasi, service type, profil provider, sertifikat, availability, ulasan, spesialisasi, dan verifikasi admin termasuk update lokasi provider serta debug log error yang lebih mudah disalin saat pencarian provider bermasalah.
// Caller: ProviderRepository.
// Dependensi: ApiClient, ProviderApiConfig, model ProviderProfile/ServiceType/Location/Certificate/Review.
// Main Functions: fetchProviders, fetchProviderDetail, fetchCurrentProviderProfile, updateProviderProfile, fetchCertificates, create/update/delete availability, fetchProviderReviews, fetchSpecializations, verifyProvider, verifyProviderCertificate.
// Side Effects: HTTP request GET/POST/PUT/PATCH/DELETE ke backend provider-related endpoints, termasuk normalisasi URL media (foto profil/sertifikat), pengiriman pasangan province/regency saat update profil, payload upload sertifikat yang diselaraskan dengan web (`provider_certificate` saja), dan debug print saat request provider gagal.

import 'dart:io';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../models/location.dart';
import '../models/provider.dart';
import '../models/service_type.dart';
import '../models/pagination.dart';
import '../models/certificate.dart';
import '../config/provider_api_config.dart';
import '../models/review.dart';
import 'api_client.dart';

class ProviderService {
  ProviderService(this._apiClient, this._config);

  final ApiClient _apiClient;
  final ProviderApiConfig _config;

  void _debugLog(String message) {
    if (kDebugMode) {
      debugPrint('[ProviderService] $message');
    }
  }

  String? _toAbsoluteUrl(String? raw) {
    final value = raw?.trim();
    if (value == null || value.isEmpty) {
      return null;
    }

    if (value.startsWith('http://') || value.startsWith('https://')) {
      return value;
    }

    final base = Uri.parse(_apiClient.dio.options.baseUrl);
    final origin = '${base.scheme}://${base.authority}';

    if (value.startsWith('//')) {
      return '${base.scheme}:$value';
    }

    if (value.startsWith('/')) {
      return '$origin$value';
    }

    return '$origin/$value';
  }

  Map<String, dynamic> _normalizeProviderPayload(Map<String, dynamic> raw) {
    final normalized = Map<String, dynamic>.from(raw);

    final directImage =
        normalized['profile_image_url']?.toString() ??
        normalized['image_url']?.toString();
    final normalizedImage = _toAbsoluteUrl(directImage);
    if (normalizedImage != null && normalizedImage.isNotEmpty) {
      normalized['profile_image_url'] = normalizedImage;
      normalized['image_url'] = normalizedImage;
    }

    final userRaw = normalized['user'];
    if (userRaw is Map<String, dynamic>) {
      final userMap = Map<String, dynamic>.from(userRaw);
      final userImage =
          userMap['image_url']?.toString() ??
          userMap['profile_image_url']?.toString();
      final normalizedUserImage = _toAbsoluteUrl(userImage);
      if (normalizedUserImage != null && normalizedUserImage.isNotEmpty) {
        userMap['image_url'] = normalizedUserImage;
        userMap['profile_image_url'] = normalizedUserImage;
      }
      normalized['user'] = userMap;
    }

    final rawCertifications =
        normalized['certifications'] ??
        normalized['provider_certifications'] ??
        normalized['certification_items'];
    if (rawCertifications is List) {
      final normalizedCerts = rawCertifications
          .whereType<Map<String, dynamic>>()
          .map((item) {
            final cert = Map<String, dynamic>.from(item);
            final certUrl = cert['file_url']?.toString();
            final normalizedCertUrl = _toAbsoluteUrl(certUrl);
            if (normalizedCertUrl != null && normalizedCertUrl.isNotEmpty) {
              cert['file_url'] = normalizedCertUrl;
            }
            return cert;
          })
          .toList();
      normalized['certifications'] = normalizedCerts;
      normalized['provider_certifications'] = normalizedCerts;
      normalized['certification_items'] = normalizedCerts;
    }

    return normalized;
  }

  Future<PaginatedList<ProviderProfile>> fetchProviders({
    Map<String, dynamic>? query,
  }) async {
    final mapped = _config.mapQuery(query);
    _debugLog(
      'fetchProviders request -> baseUrl=${_apiClient.dio.options.baseUrl}, '
      'path=${_config.providersListPath}, query=$mapped',
    );
    late final Response<dynamic> response;
    try {
      response = await _apiClient.dio.get(
        _config.providersListPath,
        queryParameters: mapped,
      );
    } on DioException catch (error) {
      _debugLog(
        'fetchProviders DioException -> status=${error.response?.statusCode}, '
        'query=$mapped, data=${error.response?.data}, message=${error.message}',
      );
      rethrow;
    }
    final items = response.data['data']?['items'];
    final meta = response.data['data']?['pagination'];

    final providers = (items is! List)
        ? <ProviderProfile>[]
        : items
              .whereType<Map<String, dynamic>>()
          .map((e) => ProviderProfile.fromJson(_normalizeProviderPayload(e)))
              .toList();

    final pagination = meta is Map<String, dynamic>
        ? PaginationMeta.fromJson(meta)
        : PaginationMeta(
            total: providers.length,
            page: 1,
            limit: 10,
            totalPages: 1,
          );

    return PaginatedList(items: providers, pagination: pagination);
  }

  Future<ProviderProfile> fetchProviderDetail(String id) async {
    _debugLog('fetchProviderDetail request -> id=$id');
    late final Response<dynamic> response;
    try {
      response = await _apiClient.dio.get(_config.detailPathFor(id));
    } on DioException catch (error) {
      _debugLog(
        'fetchProviderDetail DioException -> status=${error.response?.statusCode}, '
        'id=$id, data=${error.response?.data}, message=${error.message}',
      );
      rethrow;
    }
    final provider = response.data['data']?['provider'] as Map<String, dynamic>;
    return ProviderProfile.fromJson(_normalizeProviderPayload(provider));
  }

  Future<List<ServiceType>> fetchServiceTypes() async {
    _debugLog('fetchServiceTypes request -> path=${_config.serviceTypesPath}');
    late final Response<dynamic> response;
    try {
      response = await _apiClient.dio.get(_config.serviceTypesPath);
    } on DioException catch (error) {
      _debugLog(
        'fetchServiceTypes DioException -> status=${error.response?.statusCode}, '
        'data=${error.response?.data}, message=${error.message}',
      );
      rethrow;
    }
    final items = response.data['data']?['items'] ?? response.data['data'];
    if (items is! List) return const [];
    return items
        .whereType<Map<String, dynamic>>()
        .map((e) => ServiceType.fromJson(e))
        .toList();
  }

  Future<List<LocationItem>> fetchProvinces() async {
    _debugLog('fetchProvinces request -> path=${_config.provincesPath}');
    late final Response<dynamic> response;
    try {
      response = await _apiClient.dio.get(_config.provincesPath);
    } on DioException catch (error) {
      _debugLog(
        'fetchProvinces DioException -> status=${error.response?.statusCode}, '
        'data=${error.response?.data}, message=${error.message}',
      );
      rethrow;
    }
    final data = response.data['data'];
    final items = data is List ? data : data?['items'];
    if (items is! List) return const [];
    return items
        .whereType<Map<String, dynamic>>()
        .map(LocationItem.fromJson)
        .toList();
  }

  Future<List<LocationItem>> fetchRegencies(String provinceId) async {
    final path = _config.regenciesPath.replaceAll('{provinceId}', provinceId);
    _debugLog('fetchRegencies request -> path=$path, provinceId=$provinceId');
    late final Response<dynamic> response;
    try {
      response = await _apiClient.dio.get(path);
    } on DioException catch (error) {
      _debugLog(
        'fetchRegencies DioException -> status=${error.response?.statusCode}, '
        'provinceId=$provinceId, data=${error.response?.data}, message=${error.message}',
      );
      rethrow;
    }
    final data = response.data['data'];
    final items = data is List ? data : data?['items'];
    if (items is! List) return const [];
    return items
        .whereType<Map<String, dynamic>>()
        .map(LocationItem.fromJson)
        .toList();
  }

  Future<ProviderProfile> fetchCurrentProviderProfile() async {
    final response = await _apiClient.dio.get('/api/v1/providers/me/profile');
    final data = response.data['data']?['provider'] as Map<String, dynamic>;
    return ProviderProfile.fromJson(_normalizeProviderPayload(data));
  }

  Future<ProviderProfile> updateProviderProfile({
    String? bio,
    double? pricePerHour,
    String? baseLocationCity,
    int? yearsExperience,
    String? provinceId,
    String? provinceName,
    String? regencyId,
    String? regencyName,
  }) async {
    final payload = <String, dynamic>{};
    if (bio != null) payload['bio'] = bio;
    if (pricePerHour != null) payload['price_per_hour'] = pricePerHour;
    if (provinceId != null) payload['province_id'] = provinceId;
    if (provinceName != null) payload['province_name'] = provinceName;
    if (regencyId != null) payload['regency_id'] = regencyId;
    if (regencyName != null) payload['regency_name'] = regencyName;
    if (baseLocationCity != null) {
      payload['base_location_city'] = baseLocationCity;
    }
    if (yearsExperience != null) payload['years_experience'] = yearsExperience;

    final response = await _apiClient.dio.put(
      '/api/v1/providers/me/profile',
      data: payload,
    );
    final data = response.data['data']?['provider'] as Map<String, dynamic>;
    return ProviderProfile.fromJson(_normalizeProviderPayload(data));
  }

  Future<List<ProviderCertificate>> fetchCertificates() async {
    final response = await _apiClient.dio.get(
      '/api/v1/providers/me/certifications',
    );
    final items = response.data['data']?['certifications'];
    if (items is! List) return const [];
    return items
        .whereType<Map<String, dynamic>>()
        .map((item) {
          final normalized = Map<String, dynamic>.from(item);
          final normalizedUrl =
              _toAbsoluteUrl(normalized['file_url']?.toString()) ?? '';
          if (normalizedUrl.isNotEmpty) {
            normalized['file_url'] = normalizedUrl;
          }
          return ProviderCertificate.fromJson(normalized);
        })
        .toList();
  }

  Future<ProviderCertificate> uploadCertificate(
    File file, {
    required String name,
    DateTime? expiresAt,
    void Function(int sentBytes, int totalBytes)? onSendProgress,
  }) async {
    // Backend expects multipart file field `certificate_file`.
    final formData = FormData.fromMap({
      'certificate_file': await MultipartFile.fromFile(
        file.path,
        filename: file.path.split('/').last,
      ),
    });

    final response = await _apiClient.dio.post(
      '/api/v1/providers/me/certifications',
      data: formData,
      onSendProgress: onSendProgress,
      options: Options(contentType: 'multipart/form-data'),
    );
    final data =
        response.data['data']?['certification'] as Map<String, dynamic>;
    final normalized = Map<String, dynamic>.from(data);
    final normalizedUrl = _toAbsoluteUrl(normalized['file_url']?.toString());
    if (normalizedUrl != null && normalizedUrl.isNotEmpty) {
      normalized['file_url'] = normalizedUrl;
    }
    return ProviderCertificate.fromJson(normalized);
  }

  Future<ProviderAvailability> createAvailability({
    required int dayOfWeek,
    required String startTime,
    required String endTime,
    bool isActive = true,
  }) async {
    final response = await _apiClient.dio.post(
      '/api/v1/providers/me/availabilities',
      data: {
        'day_of_week': dayOfWeek,
        'start_time': startTime,
        'end_time': endTime,
        'is_active': isActive,
      },
    );
    final data = response.data['data']?['availability'] as Map<String, dynamic>;
    return ProviderAvailability.fromJson(data);
  }

  Future<ProviderAvailability> updateAvailability(
    String availabilityId, {
    int? dayOfWeek,
    String? startTime,
    String? endTime,
    bool? isActive,
  }) async {
    final payload = <String, dynamic>{};
    if (dayOfWeek != null) payload['day_of_week'] = dayOfWeek;
    if (startTime != null) payload['start_time'] = startTime;
    if (endTime != null) payload['end_time'] = endTime;
    if (isActive != null) payload['is_active'] = isActive;

    final response = await _apiClient.dio.put(
      '/api/v1/providers/me/availabilities/$availabilityId',
      data: payload,
    );
    final data = response.data['data']?['availability'] as Map<String, dynamic>;
    return ProviderAvailability.fromJson(data);
  }

  Future<void> deleteAvailability(String availabilityId) async {
    await _apiClient.dio.delete(
      '/api/v1/providers/me/availabilities/$availabilityId',
    );
  }

  Future<void> deleteCertificate(String certificateId) async {
    await _apiClient.dio.delete(
      '/api/v1/providers/me/certifications/$certificateId',
    );
  }

  Future<List<ProviderSpecialization>> fetchSpecializations() async {
    final response = await _apiClient.dio.get('/api/v1/providers/me/profile');
    final items = response.data['data']?['provider']?['specializations'];
    if (items is! List) return const [];
    return items
        .whereType<Map<String, dynamic>>()
        .map((e) => ProviderSpecialization.fromJson(e))
        .toList();
  }

  Future<List<ReviewItem>> fetchProviderReviews(
    String providerId, {
    int limit = 3,
  }) async {
    final response = await _apiClient.dio.get(
      '/api/v1/reviews/providers/$providerId/reviews',
      queryParameters: {'page': 1, 'limit': limit},
    );
    final items = response.data['data']?['items'];
    if (items is! List) return const [];
    return items
        .whereType<Map<String, dynamic>>()
        .map(ReviewItem.fromJson)
        .toList();
  }

  Future<ProviderSpecialization> addSpecialization(String serviceTypeId) async {
    final response = await _apiClient.dio.post(
      '/api/v1/providers/me/specializations',
      data: {
        'service_type_ids': [int.parse(serviceTypeId)],
      },
    );
    final items = response.data['data']?['specializations'];
    if (items is List && items.isNotEmpty) {
      return ProviderSpecialization.fromJson(
        items.last as Map<String, dynamic>,
      );
    }
    return ProviderSpecialization.fromJson({'service_type_id': serviceTypeId});
  }

  Future<void> removeSpecialization(String serviceTypeId) async {
    await _apiClient.dio.delete(
      '/api/v1/providers/me/specializations/$serviceTypeId',
    );
  }

  Future<ProviderProfile> verifyProvider(
    String providerId,
    String verificationStatus,
  ) async {
    final response = await _apiClient.dio.patch(
      '/api/v1/providers/$providerId/verification',
      data: {'verification_status': verificationStatus},
    );
    final data = response.data['data']?['provider'] as Map<String, dynamic>;
    return ProviderProfile.fromJson(_normalizeProviderPayload(data));
  }

  Future<ProviderCertificate> verifyProviderCertificate(
    String providerId,
    String certificateId,
    String verificationStatus,
  ) async {
    final isVerified = verificationStatus.toLowerCase() == 'approved';

    Future<ProviderCertificate> parseCertification(
      Response<dynamic> response,
    ) async {
      final raw =
          (response.data['data']?['certification'] ??
                  response.data['data']?['certificate'])
              as Map<String, dynamic>;
      final normalized = Map<String, dynamic>.from(raw);
      final normalizedUrl = _toAbsoluteUrl(normalized['file_url']?.toString());
      if (normalizedUrl != null && normalizedUrl.isNotEmpty) {
        normalized['file_url'] = normalizedUrl;
      }
      return ProviderCertificate.fromJson(normalized);
    }

    try {
      final response = await _apiClient.dio.patch(
        '/api/v1/providers/certifications/$certificateId/verification',
        data: {'is_verified': isVerified},
      );
      return parseCertification(response);
    } on DioException {
      // Backward-compat fallback for deployments that still expect provider-scoped path.
      final response = await _apiClient.dio.patch(
        '/api/v1/providers/$providerId/certifications/$certificateId/verification',
        data: {'verification_status': verificationStatus},
      );
      return parseCertification(response);
    }
  }
}

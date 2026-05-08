// Tujuan: Adapter HTTP untuk listing/detail provider, lokasi, service type, profil provider, sertifikat, availability, ulasan, spesialisasi, dan verifikasi admin termasuk update lokasi provider.
// Caller: ProviderRepository.
// Dependensi: ApiClient, ProviderApiConfig, model ProviderProfile/ServiceType/Location/Certificate/Review.
// Main Functions: fetchProviders, fetchProviderDetail, fetchCurrentProviderProfile, updateProviderProfile, fetchCertificates, create/update/delete availability, fetchProviderReviews, fetchSpecializations, verifyProvider.
// Side Effects: HTTP request GET/POST/PUT/PATCH/DELETE ke backend provider-related endpoints, termasuk parsing beberapa variasi bentuk response lokasi dan pengiriman pasangan province/regency saat update profil.

import 'dart:io';
import 'package:dio/dio.dart';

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

  Future<PaginatedList<ProviderProfile>> fetchProviders({
    Map<String, dynamic>? query,
  }) async {
    final mapped = _config.mapQuery(query);
    final response = await _apiClient.dio.get(
      _config.providersListPath,
      queryParameters: mapped,
    );
    final items = response.data['data']?['items'];
    final meta = response.data['data']?['pagination'];

    final providers = (items is! List)
        ? <ProviderProfile>[]
        : items
              .whereType<Map<String, dynamic>>()
              .map((e) => ProviderProfile.fromJson(e))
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
    final response = await _apiClient.dio.get(_config.detailPathFor(id));
    final provider = response.data['data']?['provider'] as Map<String, dynamic>;
    return ProviderProfile.fromJson(provider);
  }

  Future<List<ServiceType>> fetchServiceTypes() async {
    final response = await _apiClient.dio.get(_config.serviceTypesPath);
    final items = response.data['data']?['items'] ?? response.data['data'];
    if (items is! List) return const [];
    return items
        .whereType<Map<String, dynamic>>()
        .map((e) => ServiceType.fromJson(e))
        .toList();
  }

  Future<List<LocationItem>> fetchProvinces() async {
    final response = await _apiClient.dio.get(_config.provincesPath);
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
    final response = await _apiClient.dio.get(path);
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
    return ProviderProfile.fromJson(data);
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
    return ProviderProfile.fromJson(data);
  }

  Future<List<ProviderCertificate>> fetchCertificates() async {
    final response = await _apiClient.dio.get(
      '/api/v1/providers/me/certifications',
    );
    final items = response.data['data']?['certifications'];
    if (items is! List) return const [];
    return items
        .whereType<Map<String, dynamic>>()
        .map((e) => ProviderCertificate.fromJson(e))
        .toList();
  }

  Future<ProviderCertificate> uploadCertificate(
    File file, {
    required String name,
    DateTime? expiresAt,
    void Function(int sentBytes, int totalBytes)? onSendProgress,
  }) async {
    final formData = FormData.fromMap({
      'provider_certificate': await MultipartFile.fromFile(
        file.path,
        filename: file.path.split('/').last,
      ),
      'name': name,
      if (expiresAt != null) 'expires_at': expiresAt.toIso8601String(),
    });

    final response = await _apiClient.dio.post(
      '/api/v1/providers/me/certifications',
      data: formData,
      onSendProgress: onSendProgress,
      options: Options(contentType: 'multipart/form-data'),
    );
    final data =
        response.data['data']?['certification'] as Map<String, dynamic>;
    return ProviderCertificate.fromJson(data);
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
    return ProviderProfile.fromJson(data);
  }
}

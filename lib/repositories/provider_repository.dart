// Tujuan: Repository provider dengan cache TTL untuk listing/detail/profil/certificate/availability/review/specialization dan aksi admin termasuk update lokasi provider serta invalidasi cache profil saat foto user provider berubah.
// Caller: provider screens, provider dashboard, admin dashboard, register provider flow.
// Dependensi: ProviderService, CacheService, model provider/location/service/certificate/review.
// Main Functions: getProviders, getProviderDetail, getCurrentProviderProfile, clearProviderCaches, getCertificates, create/update/delete availability, getProviderReviews, getSpecializations, verifyProvider, verifyProviderCertificate.
// Side Effects: Cache read/write/delete dan HTTP write provider actions via service, termasuk invalidasi cache setelah perubahan province/regency, foto profil provider, dan status verifikasi sertifikat.

import 'dart:convert';
import 'dart:io';

import '../models/pagination.dart';
import '../models/provider.dart';
import '../models/location.dart';
import '../models/service_type.dart';
import '../models/certificate.dart';
import '../models/review.dart';
import '../services/provider_service.dart';
import '../storage/cache_service.dart';
import '../utils/constants.dart';

class ProviderRepository {
  ProviderRepository(this._service, this._cacheService);

  final ProviderService _service;
  final CacheService _cacheService;

  Future<PaginatedList<ProviderProfile>> getProviders({
    Map<String, dynamic>? query,
  }) async {
    final cacheKey = 'provider:list:${jsonEncode(query ?? {})}';
    final cache = await _cacheService.read(cacheKey);
    if (cache != null) {
      final cachedAtRaw = cache['cached_at'];
      final dataRaw = cache['data'];
      final paginationRaw = cache['pagination'];
      final cachedAt = DateTime.tryParse((cachedAtRaw ?? '').toString());
      if (cachedAt != null &&
          DateTime.now().difference(cachedAt) < AppConstants.providerCacheTtl) {
        if (dataRaw is List && paginationRaw is Map<String, dynamic>) {
          final items = dataRaw
              .whereType<Map<String, dynamic>>()
              .map(ProviderProfile.fromJson)
              .toList();
          final pagination = PaginationMeta.fromJson(paginationRaw);
          return PaginatedList(items: items, pagination: pagination);
        }
      }
    }

    final fresh = await _service.fetchProviders(query: query);
    await _cacheService.write(
      key: cacheKey,
      value: {
        'cached_at': DateTime.now().toIso8601String(),
        'pagination': {
          'total': fresh.pagination.total,
          'page': fresh.pagination.page,
          'limit': fresh.pagination.limit,
          'total_pages': fresh.pagination.totalPages,
        },
        'data': fresh.items
            .map(
              (e) => {
                'id': e.id,
                'full_name': e.fullName,
                'base_location_city': e.baseLocationCity,
                'price_per_hour': e.pricePerHour,
                'is_verified': e.isVerified,
                'bio': e.bio,
                'years_experience': e.yearsExperience,
                'profile_image_url': e.profileImageUrl,
                'avg_rating': e.avgRating,
                'total_reviews': e.totalReviews,
                'specializations': e.specializations
                    .map((s) => {'id': s.id, 'name': s.name, 'code': s.code})
                    .toList(),
              },
            )
            .toList(),
      },
    );
    return fresh;
  }

  Future<ProviderProfile> getProviderDetail(String id) =>
      _service.fetchProviderDetail(id);

  Future<List<ServiceType>> getServiceTypes() async =>
      await _service.fetchServiceTypes();

  Future<List<LocationItem>> getProvinces() async =>
      await _service.fetchProvinces();

  Future<List<LocationItem>> getRegencies(String provinceId) async =>
      await _service.fetchRegencies(provinceId);

  Future<void> clearProviderCaches() async {
    await _cacheService.clearByPrefix('provider:');
  }

  // Current provider profile
  Future<ProviderProfile> getCurrentProviderProfile() async {
    const cacheKey = 'provider:current_profile';
    final cache = await _cacheService.read(cacheKey);
    if (cache != null) {
      final cachedAtRaw = cache['cached_at'];
      final cachedAt = DateTime.tryParse((cachedAtRaw ?? '').toString());
      if (cachedAt != null &&
          DateTime.now().difference(cachedAt) < const Duration(minutes: 5)) {
        if (cache.containsKey('data')) {
          return ProviderProfile.fromJson(
            cache['data'] as Map<String, dynamic>,
          );
        }
      }
    }

    final profile = await _service.fetchCurrentProviderProfile();
    await _cacheService.write(
      key: cacheKey,
      value: {
        'cached_at': DateTime.now().toIso8601String(),
        'data': {
          'id': profile.id,
          'full_name': profile.fullName,
          'base_location_city': profile.baseLocationCity,
          'price_per_hour': profile.pricePerHour,
          'is_verified': profile.isVerified,
          'bio': profile.bio,
          'years_experience': profile.yearsExperience,
          'profile_image_url': profile.profileImageUrl,
          'avg_rating': profile.avgRating,
          'total_reviews': profile.totalReviews,
          'verification_status': profile.verificationStatus,
          'email': profile.email,
          'phone_number': profile.phoneNumber,
          'province_id': profile.provinceId,
          'province_name': profile.provinceName,
          'regency_id': profile.regencyId,
          'regency_name': profile.regencyName,
          'specializations': profile.specializations
              .map((s) => {'id': s.id, 'name': s.name, 'code': s.code})
              .toList(),
          'availabilities': profile.availabilities
              .map(
                (item) => {
                  'id': item.id,
                  'day_of_week': item.dayOfWeek,
                  'start_time': item.startTime,
                  'end_time': item.endTime,
                  'is_active': item.isActive,
                },
              )
              .toList(),
        },
      },
    );
    return profile;
  }

  Future<ProviderProfile> updateCurrentProviderProfile({
    String? bio,
    double? pricePerHour,
    String? baseLocationCity,
    int? yearsExperience,
    String? provinceId,
    String? provinceName,
    String? regencyId,
    String? regencyName,
  }) async {
    final updated = await _service.updateProviderProfile(
      bio: bio,
      pricePerHour: pricePerHour,
      baseLocationCity: baseLocationCity,
      yearsExperience: yearsExperience,
      provinceId: provinceId,
      provinceName: provinceName,
      regencyId: regencyId,
      regencyName: regencyName,
    );
    // Invalidate cache after update
    await _cacheService.delete('provider:current_profile');
    return updated;
  }

  // Certificates
  Future<List<ProviderCertificate>> getCertificates() async {
    const cacheKey = 'provider:certificates';
    final cache = await _cacheService.read(cacheKey);
    if (cache != null) {
      final cachedAtRaw = cache['cached_at'];
      final cachedAt = DateTime.tryParse((cachedAtRaw ?? '').toString());
      if (cachedAt != null &&
          DateTime.now().difference(cachedAt) < const Duration(minutes: 5)) {
        if (cache['data'] is List) {
          return (cache['data'] as List)
              .whereType<Map<String, dynamic>>()
              .map((e) => ProviderCertificate.fromJson(e))
              .toList();
        }
      }
    }

    final certificates = await _service.fetchCertificates();
    await _cacheService.write(
      key: cacheKey,
      value: {
        'cached_at': DateTime.now().toIso8601String(),
        'data': certificates.map((e) => e.toJson()).toList(),
      },
    );
    return certificates;
  }

  Future<List<ReviewItem>> getProviderReviews(
    String providerId, {
    int limit = 3,
  }) {
    return _service.fetchProviderReviews(providerId, limit: limit);
  }

  Future<ProviderCertificate> uploadCertificate(
    File file, {
    required String name,
    DateTime? expiresAt,
    void Function(int sentBytes, int totalBytes)? onSendProgress,
  }) async {
    final cert = await _service.uploadCertificate(
      file,
      name: name,
      expiresAt: expiresAt,
      onSendProgress: onSendProgress,
    );
    // Invalidate cache after upload
    await _cacheService.delete('provider:certificates');
    return cert;
  }

  Future<void> deleteCertificate(String certificateId) async {
    await _service.deleteCertificate(certificateId);
    // Invalidate cache after delete
    await _cacheService.delete('provider:certificates');
  }

  Future<ProviderAvailability> createAvailability({
    required int dayOfWeek,
    required String startTime,
    required String endTime,
    bool isActive = true,
  }) async {
    final item = await _service.createAvailability(
      dayOfWeek: dayOfWeek,
      startTime: startTime,
      endTime: endTime,
      isActive: isActive,
    );
    await _cacheService.delete('provider:current_profile');
    return item;
  }

  Future<ProviderAvailability> updateAvailability(
    String availabilityId, {
    int? dayOfWeek,
    String? startTime,
    String? endTime,
    bool? isActive,
  }) async {
    final item = await _service.updateAvailability(
      availabilityId,
      dayOfWeek: dayOfWeek,
      startTime: startTime,
      endTime: endTime,
      isActive: isActive,
    );
    await _cacheService.delete('provider:current_profile');
    return item;
  }

  Future<void> deleteAvailability(String availabilityId) async {
    await _service.deleteAvailability(availabilityId);
    await _cacheService.delete('provider:current_profile');
  }

  // Specializations
  Future<List<ProviderSpecialization>> getSpecializations() async {
    const cacheKey = 'provider:specializations';
    final cache = await _cacheService.read(cacheKey);
    if (cache != null) {
      final cachedAtRaw = cache['cached_at'];
      final cachedAt = DateTime.tryParse((cachedAtRaw ?? '').toString());
      if (cachedAt != null &&
          DateTime.now().difference(cachedAt) < const Duration(minutes: 5)) {
        if (cache['data'] is List) {
          return (cache['data'] as List)
              .whereType<Map<String, dynamic>>()
              .map((e) => ProviderSpecialization.fromJson(e))
              .toList();
        }
      }
    }

    final specs = await _service.fetchSpecializations();
    await _cacheService.write(
      key: cacheKey,
      value: {
        'cached_at': DateTime.now().toIso8601String(),
        'data': specs.map((e) => e.toJson()).toList(),
      },
    );
    return specs;
  }

  Future<ProviderSpecialization> addSpecialization(String serviceTypeId) async {
    final spec = await _service.addSpecialization(serviceTypeId);
    // Invalidate cache after add
    await _cacheService.delete('provider:specializations');
    return spec;
  }

  Future<void> removeSpecialization(String specializationId) async {
    await _service.removeSpecialization(specializationId);
    // Invalidate cache after remove
    await _cacheService.delete('provider:specializations');
  }

  Future<ProviderProfile> verifyProvider(
    String providerId,
    String verificationStatus,
  ) async {
    final updated = await _service.verifyProvider(
      providerId,
      verificationStatus,
    );
    await _cacheService.clearByPrefix('provider:list:');
    return updated;
  }

  Future<ProviderCertificate> verifyProviderCertificate(
    String providerId,
    String certificateId,
    String verificationStatus,
  ) async {
    final updated = await _service.verifyProviderCertificate(
      providerId,
      certificateId,
      verificationStatus,
    );
    await _cacheService.delete('provider:certificates');
    await _cacheService.clearByPrefix('provider:list:');
    return updated;
  }
}

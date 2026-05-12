// Tujuan: Registrasi dependency injection Riverpod untuk service, repository, storage, dan config API.
// Caller: Provider/screen di seluruh aplikasi melalui ref.watch/read.
// Dependensi: ApiClient, Auth/Provider/Booking service, repository, storage, ProviderApiConfig.
// Main Functions: secureStorageProvider, apiClientProvider, authRepositoryProvider, providerRepositoryProvider, bookingRepositoryProvider.
// Side Effects: Membuat instance service/repository saat provider dibaca.

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../repositories/auth_repository.dart';
import '../repositories/booking_repository.dart';
import '../repositories/provider_repository.dart';
import '../services/api_client.dart';
import '../services/auth_service.dart';
import '../services/booking_service.dart';
import '../services/provider_service.dart';
import '../services/push_notification_service.dart';
import '../storage/cache_service.dart';
import '../storage/secure_storage.dart';
import '../config/provider_api_config.dart';

final secureStorageProvider = Provider<AppSecureStorage>(
  (ref) => AppSecureStorage(),
);

final apiClientProvider = Provider<ApiClient>((ref) {
  return ApiClient(ref.watch(secureStorageProvider));
});

final providerApiConfigProvider = Provider<ProviderApiConfig>((ref) {
  return const ProviderApiConfig(
    providersListPath: '/api/v1/providers',
    providerDetailPathTemplate: '/api/v1/providers/{id}/profile',
    serviceTypesPath: '/api/v1/service-types',
    provincesPath: '/api/v1/locations/provinces',
    regenciesPath: '/api/v1/locations/provinces/{provinceId}/regencies',
    queryParamMap: {
      'city': 'city',
      'serviceType': 'service_type_id',
      'province': 'province_id',
      'regency': 'regency_id',
      'q': 'q',
      'page': 'page',
      'limit': 'limit',
      'minPrice': 'min_price',
      'maxPrice': 'max_price',
      'minYearsExperience': 'min_years_experience',
      'verifiedOnly': 'verified_only',
    },
  );
});

final cacheServiceProvider = Provider<CacheService>((ref) => CacheService());

final authServiceProvider = Provider<AuthService>((ref) {
  return AuthService(ref.watch(apiClientProvider));
});

final providerServiceProvider = Provider<ProviderService>((ref) {
  return ProviderService(
    ref.watch(apiClientProvider),
    ref.watch(providerApiConfigProvider),
  );
});

final bookingServiceProvider = Provider<BookingService>((ref) {
  return BookingService(ref.watch(apiClientProvider));
});

final pushNotificationServiceProvider = Provider<PushNotificationService>((ref) {
  return PushNotificationService(
    ref.watch(apiClientProvider),
    ref.watch(secureStorageProvider),
  );
});

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return AuthRepository(
    ref.watch(authServiceProvider),
    ref.watch(secureStorageProvider),
  );
});

final providerRepositoryProvider = Provider<ProviderRepository>((ref) {
  return ProviderRepository(
    ref.watch(providerServiceProvider),
    ref.watch(cacheServiceProvider),
  );
});

final bookingRepositoryProvider = Provider<BookingRepository>((ref) {
  return BookingRepository(ref.watch(bookingServiceProvider));
});

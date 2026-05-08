// Tujuan: Mengelola state list dan detail provider untuk pencarian user, termasuk debug log query akhir saat fetch gagal.
// Caller: ProviderSearchScreen dan ProviderDetailScreen.
// Dependensi: Riverpod, providerRepositoryProvider, model ProviderProfile/PaginatedList/SortOrder.
// Main Functions: providerQueryProvider, providerSortProvider, providerListProvider, providerDetailProvider, adminProviderDetailProvider.
// Side Effects: Memicu fetch provider/detail ke repository dan debug print query akhir saat terjadi error.

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/provider.dart';
import '../models/pagination.dart';
import '../models/sort_order.dart';
import 'app_providers.dart';

final providerQueryProvider = StateProvider<Map<String, dynamic>>(
  (ref) => const {},
);

final providerSortProvider = StateProvider<SortOrder?>((ref) => null);

final providerListProvider =
    FutureProvider.autoDispose<PaginatedList<ProviderProfile>>((ref) async {
      final query = ref.watch(providerQueryProvider);
      final sort = ref.watch(providerSortProvider);

      // Build final query with sort parameter if present
      final finalQuery = {...query};
      if (sort != null) {
        finalQuery['sort'] = sort.toString();
      }

      try {
        return ref
            .watch(providerRepositoryProvider)
            .getProviders(query: finalQuery);
      } catch (error) {
        if (kDebugMode) {
          debugPrint(
            '[ProviderListProvider] providerListProvider error -> '
            'query=$finalQuery, error=$error',
          );
        }
        rethrow;
      }
    });

final providerDetailProvider = FutureProvider.family<ProviderProfile, String>((
  ref,
  providerId,
) async {
  return ref.watch(providerRepositoryProvider).getProviderDetail(providerId);
});

final adminProviderDetailProvider = FutureProvider.family<ProviderProfile, String>(
  (ref, providerId) async {
    final repo = ref.watch(providerRepositoryProvider);
    final detail = await repo.getProviderDetail(providerId);

    // Fallback payload from list endpoint can contain location/image/cert fields
    // that might be absent in detail endpoint.
    final paginated = await repo.getProviders(
      query: {'verifiedOnly': false, 'limit': 50, 'page': 1},
    );
    ProviderProfile? listItem;
    for (final item in paginated.items) {
      if (item.id == providerId) {
        listItem = item;
        break;
      }
    }

    final fallback = listItem;
    if (fallback == null) {
      return detail;
    }

    final mergedSpecializations = detail.specializations.isNotEmpty
        ? detail.specializations
        : fallback.specializations;
    final mergedCertifications = detail.certifications.isNotEmpty
        ? detail.certifications
        : fallback.certifications;
    final mergedAvailabilities = detail.availabilities.isNotEmpty
        ? detail.availabilities
        : fallback.availabilities;

    return ProviderProfile(
      id: detail.id,
      fullName: detail.fullName.isNotEmpty ? detail.fullName : fallback.fullName,
      baseLocationCity: detail.baseLocationCity.isNotEmpty
          ? detail.baseLocationCity
          : fallback.baseLocationCity,
      pricePerHour: detail.pricePerHour > 0
          ? detail.pricePerHour
          : fallback.pricePerHour,
      isVerified: detail.isVerified || fallback.isVerified,
      bio: (detail.bio ?? '').trim().isNotEmpty ? detail.bio : fallback.bio,
      yearsExperience: detail.yearsExperience ?? fallback.yearsExperience,
      profileImageUrl: (detail.profileImageUrl ?? '').trim().isNotEmpty
          ? detail.profileImageUrl
          : fallback.profileImageUrl,
      avgRating: detail.avgRating ?? fallback.avgRating,
      totalReviews: detail.totalReviews ?? fallback.totalReviews,
      verificationStatus: detail.verificationStatus.isNotEmpty
          ? detail.verificationStatus
          : fallback.verificationStatus,
      email: (detail.email ?? '').trim().isNotEmpty ? detail.email : fallback.email,
      phoneNumber: (detail.phoneNumber ?? '').trim().isNotEmpty
          ? detail.phoneNumber
          : fallback.phoneNumber,
      provinceId: detail.provinceId ?? fallback.provinceId,
      provinceName: (detail.provinceName ?? '').trim().isNotEmpty
          ? detail.provinceName
          : fallback.provinceName,
      regencyId: detail.regencyId ?? fallback.regencyId,
      regencyName: (detail.regencyName ?? '').trim().isNotEmpty
          ? detail.regencyName
          : fallback.regencyName,
      specializations: mergedSpecializations,
      certifications: mergedCertifications,
      availabilities: mergedAvailabilities,
    );
  },
);

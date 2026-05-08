// Tujuan: Mengelola state list dan detail provider untuk pencarian user, termasuk debug log query akhir saat fetch gagal.
// Caller: ProviderSearchScreen dan ProviderDetailScreen.
// Dependensi: Riverpod, providerRepositoryProvider, model ProviderProfile/PaginatedList/SortOrder.
// Main Functions: providerQueryProvider, providerSortProvider, providerListProvider, providerDetailProvider.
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

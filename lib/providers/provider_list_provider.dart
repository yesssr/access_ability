// FILE: lib/providers/provider_list_provider.dart
// PURPOSE: Manage provider search list and selected provider detail state.
// Handles pagination, sorting, and filtering via state mutations.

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

      return ref
          .watch(providerRepositoryProvider)
          .getProviders(query: finalQuery);
    });

final providerDetailProvider = FutureProvider.family<ProviderProfile, String>((
  ref,
  providerId,
) async {
  return ref.watch(providerRepositoryProvider).getProviderDetail(providerId);
});

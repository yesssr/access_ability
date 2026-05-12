// FILE: lib/providers/booking_provider.dart
// PURPOSE: Manage booking list/detail with fresh detail fetches, reviewed-booking indicators, and booking form submission state.

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/booking.dart';
import 'app_providers.dart';

final bookingStatusFilterProvider = StateProvider<String?>((ref) => null);

final myBookingListProvider = FutureProvider.autoDispose<List<Booking>>((
  ref,
) async {
  final status = ref.watch(bookingStatusFilterProvider);
  final query = <String, dynamic>{'page': 1, 'limit': 20};
  if (status != null && status.isNotEmpty) {
    query['status'] = status;
  }
  return ref.watch(bookingRepositoryProvider).getMyBookings(query: query);
});

final bookingDetailProvider = FutureProvider.autoDispose
    .family<Booking, String>((ref, bookingId) async {
      return ref.watch(bookingRepositoryProvider).getBookingDetail(bookingId);
    });

final myReviewedBookingIdsProvider = FutureProvider.autoDispose<Set<String>>((
  ref,
) async {
  return ref.watch(bookingRepositoryProvider).getMyReviewedBookingIds();
});

// Tujuan: Adapter HTTP untuk create/list/detail/history/review/status booking, termasuk aksi provider seperti accept, reject, complete, cancel, dan lookup booking yang sudah pernah direview user.
// Caller: BookingRepository dan provider dashboard.
// Dependensi: ApiClient dan model Booking/BookingStatusHistory.
// Main Functions: fetchMyBookings, fetchBookingDetail, fetchMyReviewedBookingIds, createBooking, submitReview, acceptBooking, rejectBooking, completeBooking, cancelBooking.
// Side Effects: HTTP request ke /api/v1/bookings dan /api/v1/reviews; status booking dapat berubah dan daftar booking terulas user dapat dibaca untuk indikator UI tanpa fetch detail per item.

import '../models/booking.dart';
import 'api_client.dart';

class BookingService {
  BookingService(this._apiClient);

  final ApiClient _apiClient;

  Future<List<Booking>> fetchMyBookings({Map<String, dynamic>? query}) async {
    final response = await _apiClient.dio.get(
      '/api/v1/bookings/me',
      queryParameters: query,
    );
    final items = response.data['data']?['items'];
    if (items is! List) return const [];
    return items
        .whereType<Map<String, dynamic>>()
        .map(Booking.fromJson)
        .toList();
  }

  Future<Booking> fetchBookingDetail(String bookingId) async {
    final response = await _apiClient.dio.get('/api/v1/bookings/$bookingId');
    final booking = response.data['data']?['booking'] as Map<String, dynamic>;
    return Booking.fromJson(booking);
  }

  Future<Set<String>> fetchMyReviewedBookingIds() async {
    final reviewedIds = <String>{};
    var page = 1;
    var totalPages = 1;

    do {
      final response = await _apiClient.dio.get(
        '/api/v1/reviews/me',
        queryParameters: {'page': page, 'limit': 50},
      );
      final data = response.data['data'];
      final items = data?['items'];
      if (items is List) {
        for (final item in items.whereType<Map<String, dynamic>>()) {
          final bookingId = (item['booking_id'] ?? '').toString();
          if (bookingId.isNotEmpty) {
            reviewedIds.add(bookingId);
          }
        }
      }
      totalPages =
          int.tryParse((data?['pagination']?['total_pages'] ?? 1).toString()) ??
          1;
      page += 1;
    } while (page <= totalPages);

    return reviewedIds;
  }

  Future<List<BookingStatusHistory>> fetchBookingHistory(
    String bookingId,
  ) async {
    final response = await _apiClient.dio.get(
      '/api/v1/bookings/$bookingId/history',
    );
    final items = response.data['data']?['histories'];
    if (items is! List) return const [];
    return items
        .whereType<Map<String, dynamic>>()
        .map(BookingStatusHistory.fromJson)
        .toList();
  }

  Future<String> createBooking(Map<String, dynamic> payload) async {
    final response = await _apiClient.dio.post(
      '/api/v1/bookings',
      data: payload,
    );
    return (response.data['data']?['booking']?['id'] ?? '').toString();
  }

  Future<void> submitReview({
    required String bookingId,
    required int rating,
    String? comment,
  }) async {
    await _apiClient.dio.post(
      '/api/v1/reviews',
      data: {'booking_id': bookingId, 'rating': rating, 'comment': comment},
    );
  }

  Future<Booking> acceptBooking(String bookingId) async {
    final response = await _apiClient.dio.patch(
      '/api/v1/bookings/$bookingId/accept',
    );
    return Booking.fromJson(
      response.data['data']?['booking'] as Map<String, dynamic>,
    );
  }

  Future<Booking> completeBooking(String bookingId) async {
    final response = await _apiClient.dio.patch(
      '/api/v1/bookings/$bookingId/complete',
    );
    return Booking.fromJson(
      response.data['data']?['booking'] as Map<String, dynamic>,
    );
  }

  Future<Booking> rejectBooking(String bookingId, {required String reason}) {
    return cancelBooking(bookingId, reason: reason);
  }

  Future<Booking> cancelBooking(String bookingId, {String? reason}) async {
    final response = await _apiClient.dio.patch(
      '/api/v1/bookings/$bookingId/cancel',
      data: {'cancel_reason': reason},
    );
    return Booking.fromJson(
      response.data['data']?['booking'] as Map<String, dynamic>,
    );
  }
}

// Tujuan: Repository booking sebagai batas akses data untuk list/detail/create/review/status, termasuk aksi provider seperti reject dan lookup booking yang sudah pernah direview.
// Caller: BookingProvider, booking screens, provider dashboard.
// Dependensi: BookingService.
// Main Functions: getMyBookings, getBookingDetail, getMyReviewedBookingIds, createBooking, submitReview, accept/reject/complete/cancel booking.
// Side Effects: Meneruskan HTTP write booking/review/status ke service serta read daftar booking yang sudah dinilai.

import '../models/booking.dart';
import '../services/booking_service.dart';

class BookingRepository {
  BookingRepository(this._service);

  final BookingService _service;

  Future<List<Booking>> getMyBookings({Map<String, dynamic>? query}) {
    return _service.fetchMyBookings(query: query);
  }

  Future<Booking> getBookingDetail(String bookingId) {
    return _service.fetchBookingDetail(bookingId);
  }

  Future<Set<String>> getMyReviewedBookingIds() {
    return _service.fetchMyReviewedBookingIds();
  }

  Future<List<BookingStatusHistory>> getBookingHistory(String bookingId) {
    return _service.fetchBookingHistory(bookingId);
  }

  Future<String> createBooking(Map<String, dynamic> payload) {
    return _service.createBooking(payload);
  }

  Future<void> submitReview({
    required String bookingId,
    required int rating,
    String? comment,
  }) {
    return _service.submitReview(
      bookingId: bookingId,
      rating: rating,
      comment: comment,
    );
  }

  Future<Booking> acceptBooking(String bookingId) =>
      _service.acceptBooking(bookingId);

  Future<Booking> rejectBooking(String bookingId, {required String reason}) =>
      _service.rejectBooking(bookingId, reason: reason);

  Future<Booking> completeBooking(String bookingId) =>
      _service.completeBooking(bookingId);

  Future<Booking> cancelBooking(String bookingId, {String? reason}) {
    return _service.cancelBooking(bookingId, reason: reason);
  }
}

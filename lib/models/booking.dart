// Tujuan: Mapping payload booking, identitas user/provider, waktu pembuatan, review, dan status history dari backend termasuk pelaku perubahan status booking.
// Caller: BookingService, BookingCard, booking screens, provider dashboard.
// Dependensi: Payload /api/v1/bookings dan /api/v1/bookings/:id/history.
// Main Functions: Booking.fromJson, BookingStatusHistory.fromJson, BookingHistoryActor.fromJson.
// Side Effects: Tidak ada; parsing data lokal.

class Booking {
  const Booking({
    required this.id,
    required this.bookingCode,
    required this.status,
    required this.bookingDate,
    required this.createdAt,
    required this.startTime,
    required this.endTime,
    required this.totalPrice,
    this.providerName,
    this.providerEmail,
    this.userName,
    this.userEmail,
    this.serviceTypeName,
    this.requestNotes,
    this.cancelReason,
    this.locationLat,
    this.locationLng,
    this.histories = const [],
  });

  final String id;
  final String bookingCode;
  final String status;
  final String bookingDate;
  final String createdAt;
  final String startTime;
  final String endTime;
  final double totalPrice;
  final String? providerName;
  final String? providerEmail;
  final String? userName;
  final String? userEmail;
  final String? serviceTypeName;
  final String? requestNotes;
  final String? cancelReason;
  final double? locationLat;
  final double? locationLng;
  final List<BookingStatusHistory> histories;

  factory Booking.fromJson(Map<String, dynamic> json) {
    final provider = json['provider'];
    final providerProfile = json['providerProfile'];
    final serviceType = json['service_type'];
    final serviceTypeCamel = json['serviceType'];
    final user = json['user'];
    final historiesRaw = json['statusHistories'];
    String? providerName;
    String? providerEmail;
    if (provider is Map<String, dynamic>) {
      providerName = provider['full_name']?.toString();
      providerEmail = provider['email']?.toString();
    } else if (providerProfile is Map) {
      final providerUser = providerProfile['user'];
      if (providerUser is Map) {
        providerName = providerUser['full_name']?.toString();
        providerEmail = providerUser['email']?.toString();
      }
    }

    String? serviceTypeName;
    if (serviceType is Map<String, dynamic>) {
      serviceTypeName = serviceType['name']?.toString();
    } else if (serviceTypeCamel is Map) {
      serviceTypeName = serviceTypeCamel['name']?.toString();
    }
    return Booking(
      id: (json['id'] ?? '').toString(),
      bookingCode: (json['booking_code'] ?? '').toString(),
      status: (json['status'] ?? 'pending').toString(),
      bookingDate: (json['booking_date'] ?? '').toString(),
      createdAt: (json['created_at'] ?? '').toString(),
      startTime: (json['start_time'] ?? '').toString(),
      endTime: (json['end_time'] ?? '').toString(),
      totalPrice:
          double.tryParse(
            (json['total_price'] ?? json['price_estimate'] ?? 0).toString(),
          ) ??
          0,
      providerName: providerName,
      providerEmail: providerEmail,
      userName: user is Map<String, dynamic>
          ? user['full_name']?.toString()
          : null,
      userEmail: user is Map<String, dynamic>
          ? user['email']?.toString()
          : null,
      serviceTypeName: serviceTypeName,
      requestNotes: json['request_notes']?.toString(),
      cancelReason: json['cancel_reason']?.toString(),
      locationLat: double.tryParse((json['location_lat'] ?? '').toString()),
      locationLng: double.tryParse((json['location_lng'] ?? '').toString()),
      histories: historiesRaw is List
          ? historiesRaw
                .whereType<Map<String, dynamic>>()
                .map(BookingStatusHistory.fromJson)
                .toList()
          : const [],
    );
  }
}

class BookingStatusHistory {
  const BookingStatusHistory({
    required this.id,
    required this.bookingId,
    required this.fromStatus,
    required this.toStatus,
    this.changedBy,
    required this.changedAt,
    this.notes,
    this.changedByUser,
  });

  final String id;
  final String bookingId;
  final String? fromStatus;
  final String toStatus;
  final String? changedBy;
  final String changedAt;
  final String? notes;
  final BookingHistoryActor? changedByUser;

  factory BookingStatusHistory.fromJson(Map<String, dynamic> json) {
    final changedByUser = json['changedByUser'];
    return BookingStatusHistory(
      id: (json['id'] ?? '').toString(),
      bookingId: (json['booking_id'] ?? '').toString(),
      fromStatus: json['from_status']?.toString(),
      toStatus: (json['to_status'] ?? '').toString(),
      changedBy: json['changed_by']?.toString(),
      changedAt: (json['changed_at'] ?? '').toString(),
      notes: json['notes']?.toString(),
      changedByUser: changedByUser is Map<String, dynamic>
          ? BookingHistoryActor.fromJson(changedByUser)
          : null,
    );
  }
}

class BookingHistoryActor {
  const BookingHistoryActor({
    required this.id,
    this.fullName,
    this.email,
    this.role,
  });

  final String id;
  final String? fullName;
  final String? email;
  final String? role;

  String get displayName {
    if ((fullName ?? '').trim().isNotEmpty) {
      return fullName!.trim();
    }
    if ((email ?? '').trim().isNotEmpty) {
      return email!.trim();
    }
    return 'Pengguna';
  }

  factory BookingHistoryActor.fromJson(Map<String, dynamic> json) {
    return BookingHistoryActor(
      id: (json['id'] ?? '').toString(),
      fullName: json['full_name']?.toString(),
      email: json['email']?.toString(),
      role: json['role']?.toString(),
    );
  }
}

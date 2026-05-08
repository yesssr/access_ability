// Tujuan: Mapping objek provider profile, sertifikasi, jadwal tersedia, dan relasi layanan dari response backend termasuk identitas lokasi dan fallback foto profil dari relasi user untuk form edit provider.
// Caller: ProviderService, ProviderRepository, provider/search/detail/dashboard screens.
// Dependensi: ServiceType, ProviderCertificate model, dan payload provider backend.
// Main Functions: ProviderProfile.fromJson, ProviderAvailability.fromJson.
// Side Effects: Tidak ada; parsing data lokal.

import 'certificate.dart';
import 'service_type.dart';

class ProviderProfile {
  const ProviderProfile({
    required this.id,
    required this.fullName,
    required this.baseLocationCity,
    required this.pricePerHour,
    required this.isVerified,
    this.bio,
    this.yearsExperience,
    this.profileImageUrl,
    this.avgRating,
    this.totalReviews,
    this.verificationStatus = 'pending',
    this.email,
    this.phoneNumber,
    this.provinceId,
    this.provinceName,
    this.regencyId,
    this.regencyName,
    this.specializations = const [],
    this.certifications = const [],
    this.availabilities = const [],
  });

  final String id;
  final String fullName;
  final String baseLocationCity;
  final double pricePerHour;
  final bool isVerified;
  final String? bio;
  final int? yearsExperience;
  final String? profileImageUrl;
  final double? avgRating;
  final int? totalReviews;
  final String verificationStatus;
  final String? email;
  final String? phoneNumber;
  final String? provinceId;
  final String? provinceName;
  final String? regencyId;
  final String? regencyName;
  final List<ServiceType> specializations;
  final List<ProviderCertificate> certifications;
  final List<ProviderAvailability> availabilities;

  static double _readDouble(dynamic value) {
    if (value is num) {
      return value.toDouble();
    }
    return double.tryParse((value ?? '').toString()) ?? 0;
  }

  static int? _readInt(dynamic value) {
    if (value is num) {
      return value.toInt();
    }
    return int.tryParse((value ?? '').toString());
  }

  static bool _readBool(dynamic value) {
    if (value is bool) {
      return value;
    }
    final normalized = (value ?? '').toString().toLowerCase();
    return normalized == 'true' || normalized == '1';
  }

  factory ProviderProfile.fromJson(Map<String, dynamic> json) {
    final specsRaw = json['specializations'];
    final certificationsRaw =
        json['certifications'] ??
        json['provider_certifications'] ??
        json['certification_items'];
    final availabilitiesRaw = json['availabilities'];
    final List<ServiceType> specs;
    if (specsRaw is List) {
      specs = specsRaw
          .map((e) {
            if (e is Map<String, dynamic>) {
              final serviceType = e['serviceType'];
              if (serviceType is Map<String, dynamic>) {
                return ServiceType.fromJson(serviceType);
              }
              return ServiceType.fromJson(e);
            }
            return null;
          })
          .whereType<ServiceType>()
          .toList();
    } else {
      specs = const [];
    }

    final certifications = certificationsRaw is List
        ? certificationsRaw
              .whereType<Map<String, dynamic>>()
              .map(ProviderCertificate.fromJson)
              .toList()
        : const <ProviderCertificate>[];

    final availabilities = availabilitiesRaw is List
        ? availabilitiesRaw
              .whereType<Map<String, dynamic>>()
              .map(ProviderAvailability.fromJson)
              .toList()
        : const <ProviderAvailability>[];

    return ProviderProfile(
      id: (json['id'] ?? '').toString(),
      fullName: (json['full_name'] ?? json['user']?['full_name'] ?? '')
          .toString(),
      baseLocationCity: (json['base_location_city'] ?? '-').toString(),
      pricePerHour: _readDouble(json['price_per_hour']),
      isVerified: json['is_verified'] != null
          ? _readBool(json['is_verified'])
          : (json['verification_status'] == 'verified' ||
                json['verification_status'] == 'approved'),
      bio: json['bio']?.toString(),
      yearsExperience: _readInt(json['years_experience']),
      profileImageUrl:
          (json['profile_image_url'] ??
                  json['image_url'] ??
                  json['user']?['image_url'] ??
                  json['user']?['profile_image_url'])
              ?.toString(),
      avgRating: double.tryParse(
        (json['avg_rating'] ?? json['rating'] ?? '').toString(),
      ),
      totalReviews: _readInt(json['total_reviews']),
      verificationStatus: (json['verification_status'] ?? 'pending').toString(),
      email: (json['email'] ?? json['user']?['email'])?.toString(),
      phoneNumber: (json['phone_number'] ?? json['user']?['phone_number'])
          ?.toString(),
      provinceId: json['province_id']?.toString(),
      provinceName: json['province_name']?.toString(),
      regencyId: json['regency_id']?.toString(),
      regencyName: json['regency_name']?.toString(),
      specializations: specs,
      certifications: certifications,
      availabilities: availabilities,
    );
  }
}

class ProviderAvailability {
  const ProviderAvailability({
    required this.id,
    required this.dayOfWeek,
    required this.startTime,
    required this.endTime,
    required this.isActive,
  });

  final String id;
  final int dayOfWeek;
  final String startTime;
  final String endTime;
  final bool isActive;

  factory ProviderAvailability.fromJson(Map<String, dynamic> json) {
    final rawDayOfWeek = json['day_of_week'];
    final rawIsActive = json['is_active'];

    return ProviderAvailability(
      id: (json['id'] ?? '').toString(),
      dayOfWeek: rawDayOfWeek is num
          ? rawDayOfWeek.toInt()
          : int.tryParse((rawDayOfWeek ?? '').toString()) ?? 0,
      startTime: (json['start_time'] ?? '').toString(),
      endTime: (json['end_time'] ?? '').toString(),
      isActive: rawIsActive is bool
          ? rawIsActive
          : ![
              'false',
              '0',
            ].contains((rawIsActive ?? '').toString().toLowerCase()),
    );
  }
}

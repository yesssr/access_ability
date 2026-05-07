// Tujuan: Merepresentasikan sertifikat provider dan spesialisasi provider dari response backend dengan fallback field yang longgar.
// Caller: ProviderService, ProviderRepository, certificate/specialization dashboard tab.
// Dependensi: Payload backend provider certificate dan specialization.
// Main Functions: ProviderCertificate.fromJson, ProviderSpecialization.fromJson.
// Side Effects: Tidak ada; parsing data lokal.

class ProviderCertificate {
  const ProviderCertificate({
    required this.id,
    required this.providerId,
    required this.name,
    required this.fileUrl,
    required this.uploadedAt,
    this.expiresAt,
    this.verificationStatus = 'pending',
  });

  final String id;
  final String providerId;
  final String name;
  final String fileUrl;
  final DateTime uploadedAt;
  final DateTime? expiresAt;
  final String verificationStatus; // pending, verified, rejected

  factory ProviderCertificate.fromJson(Map<String, dynamic> json) {
    final derivedName =
        json['name'] ??
        json['title'] ??
        json['certificate_name'] ??
        json['original_name'] ??
        'Sertifikat';

    return ProviderCertificate(
      id: (json['id'] ?? '').toString(),
      providerId: (json['provider_id'] ?? json['provider_profile_id'] ?? '')
          .toString(),
      name: derivedName.toString(),
      fileUrl: (json['file_url'] ?? json['certificate_url'] ?? '').toString(),
      uploadedAt:
          DateTime.tryParse(
            (json['uploaded_at'] ?? json['created_at'] ?? '').toString(),
          ) ??
          DateTime.now(),
      expiresAt: json['expires_at'] != null
          ? DateTime.tryParse(json['expires_at'].toString())
          : null,
      verificationStatus: (json['verification_status'] ?? 'pending').toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'provider_id': providerId,
      'name': name,
      'file_url': fileUrl,
      'uploaded_at': uploadedAt.toIso8601String(),
      'expires_at': expiresAt?.toIso8601String(),
      'verification_status': verificationStatus,
    };
  }

  ProviderCertificate copyWith({
    String? id,
    String? providerId,
    String? name,
    String? fileUrl,
    DateTime? uploadedAt,
    DateTime? expiresAt,
    String? verificationStatus,
  }) {
    return ProviderCertificate(
      id: id ?? this.id,
      providerId: providerId ?? this.providerId,
      name: name ?? this.name,
      fileUrl: fileUrl ?? this.fileUrl,
      uploadedAt: uploadedAt ?? this.uploadedAt,
      expiresAt: expiresAt ?? this.expiresAt,
      verificationStatus: verificationStatus ?? this.verificationStatus,
    );
  }
}

class ProviderSpecialization {
  const ProviderSpecialization({
    required this.id,
    required this.serviceTypeId,
    required this.serviceTypeName,
    required this.serviceTypeCode,
    required this.addedAt,
  });

  final String id;
  final String serviceTypeId;
  final String serviceTypeName;
  final String serviceTypeCode;
  final DateTime addedAt;

  factory ProviderSpecialization.fromJson(Map<String, dynamic> json) {
    final serviceType = json['serviceType'] ?? json['service_type'] ?? {};
    return ProviderSpecialization(
      id: (json['id'] ?? '').toString(),
      serviceTypeId: (serviceType['id'] ?? json['service_type_id'] ?? '')
          .toString(),
      serviceTypeName: (serviceType['name'] ?? json['service_type_name'] ?? '')
          .toString(),
      serviceTypeCode: (serviceType['code'] ?? json['service_type_code'] ?? '')
          .toString(),
      addedAt:
          DateTime.tryParse(
            (json['created_at'] ?? json['added_at'] ?? '').toString(),
          ) ??
          DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'service_type_id': serviceTypeId,
      'service_type_name': serviceTypeName,
      'service_type_code': serviceTypeCode,
      'added_at': addedAt.toIso8601String(),
    };
  }
}

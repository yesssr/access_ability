// Tujuan: Merepresentasikan tipe layanan dan spesialisasi provider dengan parsing id yang toleran terhadap angka string.
// Caller: ProviderProfile, provider search/detail/dashboard, specialization tab.
// Dependensi: Payload service type dari backend.
// Main Functions: ServiceType.fromJson.
// Side Effects: Tidak ada; parsing data lokal.

class ServiceType {
  const ServiceType({required this.id, required this.name, required this.code});

  final int id;
  final String name;
  final String code;

  factory ServiceType.fromJson(Map<String, dynamic> json) {
    final rawId = json['id'];
    return ServiceType(
      id: rawId is num ? rawId.toInt() : int.tryParse('$rawId') ?? 0,
      name: (json['name'] ?? '').toString(),
      code: (json['code'] ?? '').toString(),
    );
  }
}

// Tujuan: Konfigurasi endpoint dan mapping query provider agar UI tidak hard-code kontrak backend.
// Caller: app_providers.dart dan ProviderService.
// Dependensi: Backend /api/v1/providers, /api/v1/service-types, /api/v1/locations.
// Main Functions: ProviderApiConfig, mapQuery, detailPathFor.
// Side Effects: Tidak ada; hanya transformasi konfigurasi/query di memori.

class ProviderApiConfig {
  // Example: '/api/v1/providers'
  final String providersListPath;

  // Template with `{id}` placeholder, e.g. '/api/v1/providers/{id}/profile'
  final String providerDetailPathTemplate;

  final String serviceTypesPath;
  final String provincesPath;
  final String regenciesPath;

  // Map logical query keys used in the UI to backend parameter names.
  // Example: {'city': 'base_location_city', 'serviceType': 'service_type_id'}
  final Map<String, String> queryParamMap;

  // Sortable fields that can be sent to the backend
  // Example: ['price_per_hour', 'avg_rating', 'created_at']
  final List<String> sortableFields;

  // Sort query parameter name expected by backend (e.g., 'sort', 'order_by')
  final String sortParamName;

  const ProviderApiConfig({
    required this.providersListPath,
    required this.providerDetailPathTemplate,
    required this.serviceTypesPath,
    required this.provincesPath,
    required this.regenciesPath,
    this.queryParamMap = const {},
    this.sortableFields = const ['price_per_hour', 'avg_rating', 'created_at'],
    this.sortParamName = 'sort',
  });

  // Helper to map logical query to backend query parameters
  Map<String, dynamic> mapQuery(Map<String, dynamic>? logical) {
    if (logical == null) return {};
    final out = <String, dynamic>{};
    logical.forEach((key, value) {
      if (value == null) return;
      final target = queryParamMap[key] ?? key;
      out[target] = value;
    });
    return out;
  }

  // Resolve detail path for a given id
  String detailPathFor(String id) =>
      providerDetailPathTemplate.replaceAll('{id}', id);
}

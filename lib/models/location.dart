// FILE: lib/models/location.dart
// PURPOSE: Represent province and regency options for location forms.

class LocationItem {
  const LocationItem({required this.id, required this.name});

  final String id;
  final String name;

  factory LocationItem.fromJson(Map<String, dynamic> json) {
    return LocationItem(
      id: (json['id'] ?? '').toString(),
      name: (json['name'] ?? '').toString(),
    );
  }
}

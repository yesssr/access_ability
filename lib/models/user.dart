// FILE: lib/models/user.dart
// PURPOSE: Represent authenticated user data returned by backend.

class User {
  const User({
    required this.id,
    required this.fullName,
    required this.email,
    required this.role,
    this.imageUrl,
    this.phoneNumber,
  });

  final String id;
  final String fullName;
  final String email;
  final String role;
  final String? imageUrl;
  final String? phoneNumber;

  factory User.fromJson(Map<String, dynamic> json) {
    return User(
      id: (json['id'] ?? '').toString(),
      fullName: (json['full_name'] ?? '').toString(),
      email: (json['email'] ?? '').toString(),
      role: (json['role'] ?? 'user').toString(),
      imageUrl: json['image_url']?.toString(),
      phoneNumber: json['phone_number']?.toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'full_name': fullName,
      'email': email,
      'role': role,
      'image_url': imageUrl,
      'phone_number': phoneNumber,
    };
  }
}

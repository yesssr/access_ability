// FILE: lib/models/review.dart
// PURPOSE: Map provider review data shown in detail and booking pages.

class ReviewItem {
  const ReviewItem({
    required this.id,
    required this.rating,
    required this.createdAt,
    this.comment,
  });

  final String id;
  final int rating;
  final String createdAt;
  final String? comment;

  factory ReviewItem.fromJson(Map<String, dynamic> json) {
    return ReviewItem(
      id: (json['id'] ?? '').toString(),
      rating: (json['rating'] as num?)?.toInt() ?? 0,
      createdAt: (json['created_at'] ?? '').toString(),
      comment: json['comment']?.toString(),
    );
  }
}

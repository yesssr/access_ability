// FILE: lib/models/pagination.dart
// PURPOSE: Encapsulate pagination metadata (total, current page, limits, navigation hints).

class PaginationMeta {
  const PaginationMeta({
    required this.total,
    required this.page,
    required this.limit,
    required this.totalPages,
  });

  final int total;
  final int page;
  final int limit;
  final int totalPages;

  bool get hasNextPage => page < totalPages;
  bool get hasPreviousPage => page > 1;

  factory PaginationMeta.fromJson(Map<String, dynamic> json) {
    final total = (json['total'] ?? 0) as int;
    final limit = (json['limit'] ?? 10) as int;
    final page = (json['page'] ?? 1) as int;
    final totalPages =
        json['total_pages'] ?? (total > 0 ? ((total - 1) ~/ limit) + 1 : 1);

    return PaginationMeta(
      total: total,
      page: page,
      limit: limit,
      totalPages: totalPages as int,
    );
  }

  PaginationMeta copyWith({
    int? total,
    int? page,
    int? limit,
    int? totalPages,
  }) {
    return PaginationMeta(
      total: total ?? this.total,
      page: page ?? this.page,
      limit: limit ?? this.limit,
      totalPages: totalPages ?? this.totalPages,
    );
  }
}

class PaginatedList<T> {
  const PaginatedList({required this.items, required this.pagination});

  final List<T> items;
  final PaginationMeta pagination;
}

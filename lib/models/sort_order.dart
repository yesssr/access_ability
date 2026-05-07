// FILE: lib/models/sort_order.dart
// PURPOSE: Encapsulate sort field and direction.

enum SortDirection { asc, desc }

class SortOrder {
  const SortOrder({required this.field, required this.direction});

  final String field;
  final SortDirection direction;

  String get directionStr => direction == SortDirection.asc ? 'asc' : 'desc';

  @override
  String toString() => '$field:$directionStr';
}

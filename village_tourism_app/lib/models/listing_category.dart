import 'package:flutter/foundation.dart';

import 'listing.dart';

@immutable
class ListingCategory {
  static const namesByType = {
    ListingType.event: 'Event',
    ListingType.product: 'Product',
    ListingType.service: 'Service',
    ListingType.accommodation: 'Accommodation',
  };

  const ListingCategory({required this.id, required this.name});
  factory ListingCategory.fromJson(Map<String, dynamic> json) =>
      ListingCategory(id: json['id'] as int, name: json['name'] as String);
  final int id;
  final String name;
  ListingType? get type => namesByType.entries
      .where((entry) => entry.value == name)
      .firstOrNull
      ?.key;
}

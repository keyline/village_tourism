import 'package:flutter/foundation.dart';

import 'listing.dart';

@immutable
class ListingCategory {
  const ListingCategory({
    required this.id,
    required this.name,
    required this.listingTypes,
  });

  factory ListingCategory.fromJson(Map<String, dynamic> json) =>
      ListingCategory(
        id: json['id'] as int,
        name: json['name'] as String,
        listingTypes: ListingType.values
            .where(
              (type) => (json['listing_types'] as List? ?? const []).contains(
                type.name,
              ),
            )
            .toList(),
      );

  final int id;
  final String name;
  final List<ListingType> listingTypes;

  bool supportsType(ListingType type) => listingTypes.contains(type);
}

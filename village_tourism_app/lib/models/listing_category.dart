import 'package:flutter/foundation.dart';

@immutable
class ListingCategory {
  const ListingCategory({required this.id, required this.name});
  factory ListingCategory.fromJson(Map<String, dynamic> json) =>
      ListingCategory(id: json['id'] as int, name: json['name'] as String);
  final int id;
  final String name;
}

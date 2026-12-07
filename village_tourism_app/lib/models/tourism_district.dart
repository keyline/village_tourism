import 'package:flutter/foundation.dart';

@immutable
class TourismDistrict {
  const TourismDistrict({required this.id, required this.name});

  factory TourismDistrict.fromJson(Map<String, dynamic> json) {
    if (json case {'id': final int id, 'name': final String name}
        when id > 0 && name.isNotEmpty) {
      return TourismDistrict(id: '$id', name: name);
    }
    throw const FormatException('Invalid district.');
  }

  final String id;
  final String name;
}

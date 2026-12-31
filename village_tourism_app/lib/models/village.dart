import 'package:flutter/foundation.dart';

import 'tourism_state.dart';

@immutable
class Village {
  const Village({
    required this.id,
    required this.name,
    required this.state,
    required this.image,
    required this.description,
    this.district = '',
    this.stateId,
    this.districtId,
    this.hasListings = true,
  });

  factory Village.fromJson(
    Map<String, dynamic> json, {
    required TourismState state,
  }) {
    if (json
        case {
          'id': final int id,
          'name': final String name,
          'district': final String district,
          'state': final String stateName,
        }
        when id > 0 &&
            name.isNotEmpty &&
            district.isNotEmpty &&
            stateName == state.label) {
      return Village(
        id: '$id',
        name: name,
        state: state,
        district: district,
        stateId: json['state_id'] as int?,
        districtId: json['district_id'] as int?,
        hasListings: json['has_listings'] as bool? ?? true,
        image: state.image,
        description: '',
      );
    }
    throw const FormatException('Invalid village.');
  }

  final int? stateId;
  final int? districtId;
  final bool hasListings;
  String get districtKey => districtId?.toString() ?? district;
  final String district;
  final String id;
  final String name;
  final TourismState state;
  final String image;
  final String description;
}

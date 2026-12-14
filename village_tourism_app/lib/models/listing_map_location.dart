import 'package:flutter/foundation.dart';

@immutable
class ListingMapLocation {
  const ListingMapLocation({
    required this.name,
    this.district = '',
    this.state = '',
    this.latitude,
    this.longitude,
  });

  factory ListingMapLocation.fromJson(Map<String, dynamic> json) {
    double? coordinate(dynamic value) => value is num
        ? value.toDouble()
        : double.tryParse(value?.toString() ?? '');
    return ListingMapLocation(
      name: json['name'] as String,
      district: json['district'] as String? ?? '',
      state: json['state'] as String? ?? '',
      latitude: coordinate(json['latitude']),
      longitude: coordinate(json['longitude']),
    );
  }

  final String name;
  final String district;
  final String state;
  final double? latitude;
  final double? longitude;

  String get label => [name, district, state]
      .map((value) => value.trim())
      .where((value) => value.isNotEmpty)
      .toSet()
      .join(', ');

  Uri get mapsUri {
    final lat = latitude;
    final lng = longitude;
    final coordinatesValid =
        lat != null &&
        lng != null &&
        lat.isFinite &&
        lng.isFinite &&
        lat >= -90 &&
        lat <= 90 &&
        lng >= -180 &&
        lng <= 180;
    return Uri.https('www.google.com', '/maps/search/', {
      'api': '1',
      'query': coordinatesValid ? '$lat,$lng' : '$label, India',
    });
  }
}

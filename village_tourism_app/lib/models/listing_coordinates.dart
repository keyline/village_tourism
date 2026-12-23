import 'dart:math' as math;

import 'package:flutter/foundation.dart';

@immutable
class ListingMapCenter {
  const ListingMapCenter({required this.point, this.zoom = 15, this.message});

  factory ListingMapCenter.fromJson(Map<String, dynamic> json) =>
      ListingMapCenter(
        point: ListingCoordinates.fromJson(json),
        zoom: (int.tryParse(json['zoom'].toString()) ?? 15).clamp(5, 19),
        message: json['message'] is String ? json['message'] as String : null,
      );

  final ListingCoordinates point;
  final int zoom;
  final String? message;
}

@immutable
class ListingCoordinates {
  const ListingCoordinates(this.latitude, this.longitude);

  factory ListingCoordinates.fromJson(Map<String, dynamic> json) {
    final point = ListingCoordinates(
      double.parse(json['latitude'].toString()),
      double.parse(json['longitude'].toString()),
    );
    if (!point.isValid) throw const FormatException('Invalid map location.');
    return point;
  }

  final double latitude;
  final double longitude;

  bool get isValid =>
      latitude.isFinite &&
      longitude.isFinite &&
      latitude >= -90 &&
      latitude <= 90 &&
      longitude >= -180 &&
      longitude <= 180;

  ListingCoordinates offsetPixels(double dx, double dy, int zoom) {
    final world = 256.0 * math.pow(2, zoom);
    final radians = latitude.clamp(-85.05112878, 85.05112878) * math.pi / 180;
    final x = (longitude + 180) / 360 * world + dx;
    final y =
        ((1 - math.log(math.tan(radians) + 1 / math.cos(radians)) / math.pi) /
                    2 *
                    world +
                dy)
            .clamp(0, world);
    final n = math.pi * (1 - 2 * y / world);
    return ListingCoordinates(
      math.atan((math.exp(n) - math.exp(-n)) / 2) * 180 / math.pi,
      (x / world * 360) % 360 - 180,
    );
  }

  ({double x, double y}) pixelsFrom(ListingCoordinates center, int zoom) {
    final world = 256.0 * math.pow(2, zoom);
    double y(double lat) {
      final r = lat.clamp(-85.05112878, 85.05112878) * math.pi / 180;
      return (1 - math.log(math.tan(r) + 1 / math.cos(r)) / math.pi) /
          2 *
          world;
    }

    var dx = (longitude - center.longitude) / 360 * world;
    if (dx > world / 2) dx -= world;
    if (dx < -world / 2) dx += world;
    return (x: dx, y: y(latitude) - y(center.latitude));
  }
}

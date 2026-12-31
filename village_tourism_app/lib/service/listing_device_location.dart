import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/listing_coordinates.dart';

class ListingDeviceLocation {
  ListingDeviceLocation({this._preferences});

  static const permissionDeniedKey = 'location_permission_denied';
  final SharedPreferences? _preferences;

  Future<ListingCoordinates> current({bool automatic = false}) async {
    final servicesEnabled = await Geolocator.isLocationServiceEnabled();
    // Android resolves disabled location services with its native dialog.
    if (!servicesEnabled &&
        (kIsWeb || defaultTargetPlatform != TargetPlatform.android)) {
      throw const LocationServiceDisabledException();
    }
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied &&
        (!automatic || _preferences?.getBool(permissionDeniedKey) != true)) {
      final recorded = await _preferences?.setBool(permissionDeniedKey, true);
      if (!automatic || recorded == true) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.whileInUse ||
            permission == LocationPermission.always) {
          await _preferences?.setBool(permissionDeniedKey, false);
        }
      }
    }
    if (permission == LocationPermission.denied ||
        permission == LocationPermission.deniedForever) {
      throw StateError(
        'Location access is off. You can still choose the place on the map.',
      );
    }
    final position = await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        timeLimit: Duration(seconds: 20),
      ),
    );
    final point = ListingCoordinates(position.latitude, position.longitude);
    if (!point.isValid) {
      throw StateError(
        'Could not find this location. Choose the place on the map.',
      );
    }
    return point;
  }
}

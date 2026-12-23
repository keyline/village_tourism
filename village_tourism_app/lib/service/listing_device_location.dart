import 'package:geolocator/geolocator.dart';

import '../models/listing_coordinates.dart';

class ListingDeviceLocation {
  Future<ListingCoordinates> current() async {
    if (!await Geolocator.isLocationServiceEnabled()) {
      throw StateError(
        'Turn on your phone’s location, or choose the place on the map.',
      );
    }
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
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

import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'package:setu/models/listing_coordinates.dart';
import 'package:setu/models/listing_map_location.dart';
import 'package:setu/models/tourist_listing.dart';
import 'package:setu/service/listing_device_location.dart';

class FakeGps extends GeolocatorPlatform {
  bool enabled = true;
  LocationPermission permission = LocationPermission.whileInUse;
  LocationPermission requested = LocationPermission.whileInUse;
  final calls = <String>[];

  @override
  Future<bool> isLocationServiceEnabled() async {
    calls.add('enabled');
    return enabled;
  }

  @override
  Future<LocationPermission> checkPermission() async {
    calls.add('check');
    return permission;
  }

  @override
  Future<LocationPermission> requestPermission() async {
    calls.add('request');
    return requested;
  }

  @override
  Future<Position> getCurrentPosition({
    LocationSettings? locationSettings,
  }) async {
    calls.add('position');
    expect(locationSettings?.timeLimit, const Duration(seconds: 20));
    return Position(
      latitude: 0,
      longitude: 82.1,
      timestamp: DateTime(2026),
      accuracy: 10,
      altitude: 0,
      altitudeAccuracy: 0,
      heading: 0,
      headingAccuracy: 0,
      speed: 0,
      speedAccuracy: 0,
    );
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('map point projection preserves the selected place while panning and zooming', () {
    for (final zoom in [5, 15, 19]) {
      for (final origin in [
        const ListingCoordinates(19.1, 82.1),
        const ListingCoordinates(-20, -140),
        const ListingCoordinates(0, 0),
      ]) {
        final chosen = origin.offsetPixels(143, -72, zoom);
        final offset = chosen.pixelsFrom(origin, zoom);
        expect(offset.x, closeTo(143, 0.0001));
        expect(offset.y, closeTo(-72, 0.0001));
        expect(chosen.isValid, isTrue);
      }
    }
    expect(
      const ListingCoordinates(85, 179.999).offsetPixels(300, -3000, 5).isValid,
      isTrue,
    );
  });

  test('invalid coordinate pairs are rejected and zero remains valid', () {
    expect(const ListingCoordinates(0, 0).isValid, isTrue);
    for (final point in [
      const ListingCoordinates(91, 0),
      const ListingCoordinates(0, -181),
      const ListingCoordinates(double.nan, 0),
      const ListingCoordinates(0, double.infinity),
    ]) {
      expect(point.isValid, isFalse);
    }
    expect(
      () => ListingCoordinates.fromJson({'latitude': 'NaN', 'longitude': 82}),
      throwsFormatException,
    );
  });

  test(
    'listing Maps uses its exact pin while preserving village address choices',
    () {
      const listing = TouristListing(
        id: 1,
        module: 'tours',
        name: 'Village trail',
        latitude: 0,
        longitude: 82.1,
        villages: ['First village', 'Second village'],
        mapLocations: [
          ListingMapLocation(
            name: 'First village',
            latitude: 19,
            longitude: 80,
          ),
          ListingMapLocation(
            name: 'Second village',
            latitude: 20,
            longitude: 81,
          ),
        ],
      );
      expect(listing.locationsForMap, hasLength(1));
      expect(
        listing.locationsForMap.single.mapsUri.queryParameters['query'],
        '0.0,82.1',
      );
      expect(listing.villageLocations, hasLength(2));
      expect(listing.villages, ['First village', 'Second village']);
    },
  );

  test('legacy listing Maps keeps its existing village fallback', () {
    const listing = TouristListing(
      id: 1,
      module: 'attractions',
      name: 'Legacy place',
      mapLocations: [
        ListingMapLocation(name: 'Village', latitude: 19, longitude: 80),
      ],
    );
    expect(
      listing.locationsForMap.single.mapsUri.queryParameters['query'],
      '19.0,80.0',
    );
  });

  group('one-time GPS capture', () {
    late GeolocatorPlatform original;
    late FakeGps gps;
    setUp(() {
      original = GeolocatorPlatform.instance;
      gps = FakeGps();
      GeolocatorPlatform.instance = gps;
    });
    tearDown(() => GeolocatorPlatform.instance = original);

    test(
      'does not ask permission until capture is explicitly requested',
      () async {
        final service = ListingDeviceLocation();
        expect(gps.calls, isEmpty);
        final point = await service.current();
        expect(point.latitude, 0);
        expect(gps.calls, ['enabled', 'check', 'position']);
      },
    );

    test(
      'requests permission once before capturing an allowed location',
      () async {
        gps.permission = LocationPermission.denied;
        await ListingDeviceLocation().current();
        expect(gps.calls, ['enabled', 'check', 'request', 'position']);
      },
    );

    test('denial stops capture and explains the map alternative', () async {
      gps.permission = LocationPermission.denied;
      gps.requested = LocationPermission.deniedForever;
      await expectLater(
        ListingDeviceLocation().current(),
        throwsA(
          isA<StateError>().having(
            (error) => error.message,
            'message',
            contains('map'),
          ),
        ),
      );
      expect(gps.calls, ['enabled', 'check', 'request']);
    });

    test(
      'disabled services stop capture without requesting permission',
      () async {
        gps.enabled = false;
        await expectLater(ListingDeviceLocation().current(), throwsStateError);
        expect(gps.calls, ['enabled']);
      },
    );
  });
}

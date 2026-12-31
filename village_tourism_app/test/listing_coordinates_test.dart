import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'package:setu/models/listing_coordinates.dart';
import 'package:setu/models/listing_map_location.dart';
import 'package:setu/models/tourist_listing.dart';
import 'package:setu/service/listing_device_location.dart';
import 'package:shared_preferences/shared_preferences.dart';

class FakeGps extends GeolocatorPlatform {
  bool enabled = true;
  bool resolveServices = false;
  bool settingsOpened = true;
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
    if (!enabled && !resolveServices) {
      throw const LocationServiceDisabledException();
    }
    enabled = true;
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

  @override
  Future<bool> openLocationSettings() async {
    calls.add('settings');
    return settingsOpened;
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
    tearDown(() {
      GeolocatorPlatform.instance = original;
      debugDefaultTargetPlatformOverride = null;
    });

    test(
      'automatic permission denial is remembered but manual retry still works',
      () async {
        SharedPreferences.setMockInitialValues({});
        final preferences = await SharedPreferences.getInstance();
        gps.permission = LocationPermission.denied;
        gps.requested = LocationPermission.denied;

        await expectLater(
          ListingDeviceLocation(preferences: preferences)
              .current(automatic: true),
          throwsStateError,
        );
        await expectLater(
          ListingDeviceLocation(preferences: preferences)
              .current(automatic: true),
          throwsStateError,
        );
        expect(gps.calls.where((call) => call == 'request'), hasLength(1));

        gps.requested = LocationPermission.whileInUse;
        final point = await ListingDeviceLocation(preferences: preferences)
            .current();
        expect(point.isValid, isTrue);
        expect(gps.calls.where((call) => call == 'request'), hasLength(2));
      },
    );

    test(
      'an expired one-time grant can request permission on a later launch',
      () async {
        SharedPreferences.setMockInitialValues({});
        final preferences = await SharedPreferences.getInstance();
        gps.permission = LocationPermission.denied;
        gps.requested = LocationPermission.whileInUse;

        await ListingDeviceLocation(preferences: preferences)
            .current(automatic: true);
        await ListingDeviceLocation(preferences: preferences)
            .current(automatic: true);

        expect(gps.calls.where((call) => call == 'request'), hasLength(2));
        expect(gps.calls.where((call) => call == 'position'), hasLength(2));
      },
    );

    test('iOS disabled GPS does not consume the first automatic permission request', () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      SharedPreferences.setMockInitialValues({});
      final preferences = await SharedPreferences.getInstance();
      gps.enabled = false;
      gps.permission = LocationPermission.denied;
      await expectLater(
        ListingDeviceLocation(preferences: preferences)
            .current(automatic: true),
        throwsA(isA<LocationServiceDisabledException>()),
      );

      gps.enabled = true;
      final point = await ListingDeviceLocation(preferences: preferences)
          .current(automatic: true);
      expect(point.isValid, isTrue);
      expect(gps.calls.where((call) => call == 'request'), hasLength(1));
    });

    test(
      'permanent denial never opens a permission prompt automatically',
      () async {
        SharedPreferences.setMockInitialValues({});
        final preferences = await SharedPreferences.getInstance();
        gps.permission = LocationPermission.deniedForever;
        await expectLater(
          ListingDeviceLocation(preferences: preferences)
              .current(automatic: true),
          throwsStateError,
        );
        expect(gps.calls, ['enabled', 'check']);
      },
    );

    test('automatic mode avoids permission prompts when preferences are unavailable', () async {
      gps.permission = LocationPermission.denied;
      await expectLater(
        ListingDeviceLocation().current(automatic: true),
        throwsStateError,
      );
      expect(gps.calls, ['enabled', 'check']);
    });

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
      'Android cancellation stops capture after native resolution is attempted',
      () async {
        debugDefaultTargetPlatformOverride = TargetPlatform.android;
        gps.enabled = false;
        await expectLater(
          ListingDeviceLocation().current(),
          throwsA(isA<LocationServiceDisabledException>()),
        );
        expect(gps.calls, ['enabled', 'check', 'position']);
      },
    );

    test(
      'Android requests permission before the native services dialog',
      () async {
        debugDefaultTargetPlatformOverride = TargetPlatform.android;
        gps.enabled = false;
        gps.resolveServices = true;
        gps.permission = LocationPermission.denied;
        final point = await ListingDeviceLocation().current();
        expect(point.isValid, isTrue);
        expect(gps.calls, ['enabled', 'check', 'request', 'position']);
      },
    );

    test(
      'iOS disabled services stop capture without requesting permission',
      () async {
        debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
        gps.enabled = false;
        await expectLater(
          ListingDeviceLocation().current(),
          throwsA(isA<LocationServiceDisabledException>()),
        );
        expect(gps.calls, ['enabled']);
      },
    );
  });
}

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:setu/models/listing_map_location.dart';
import 'package:setu/models/tourist_listing.dart';
import 'package:setu/theme/app_theme.dart';
import 'package:setu/widgets/listing_location.dart';

import 'tourist_catalog_repository_test.dart' show publicListing;

void main() {
  test(
    'API coordinates select a precise pin and older responses use place names',
    () {
      final json = publicListing();
      json['villages'] = [
        {
          'id': 41,
          'name': 'Dasmantpur',
          'latitude': '19.04568',
          'longitude': 82.921246,
        },
        {'id': 42, 'name': 'Kotpad', 'latitude': null, 'longitude': null},
      ];
      final listing = TouristListing.fromJson(
        json,
        Uri.parse('https://setu.test/api/v1/'),
      );
      expect(listing.locationsForMap.first.mapsUri.queryParameters, {
        'api': '1',
        'query': '19.04568,82.921246',
      });
      expect(
        listing.locationsForMap.last.mapsUri.queryParameters['query'],
        'Kotpad, Koraput, Odisha, India',
      );
      final older = TouristListing.fromJson(
        publicListing(),
        Uri.parse('https://setu.test/api/v1/'),
      );
      expect(
        older.locationsForMap.single.mapsUri.queryParameters['query'],
        'Dasmantpur, Koraput, Odisha, India',
      );
    },
  );

  test(
    'invalid and incomplete coordinates fall back to safely encoded names',
    () {
      for (final coordinates in [
        (91.0, 82.0),
        (19.0, -181.0),
        (double.nan, 82.0),
        (double.infinity, 82.0),
        (null, 82.0),
        (19.0, null),
      ]) {
        final place = ListingMapLocation(
          name: 'Craft & Heritage #1',
          district: 'Koraput',
          state: 'Odisha',
          latitude: coordinates.$1,
          longitude: coordinates.$2,
        );
        expect(place.mapsUri.host, 'www.google.com');
        expect(
          place.mapsUri.queryParameters['query'],
          'Craft & Heritage #1, Koraput, Odisha, India',
        );
        expect(place.mapsUri.fragment, isEmpty);
      }
      expect(
        const ListingMapLocation(
          name: 'Equator',
          latitude: 0,
          longitude: 0,
        ).mapsUri.queryParameters['query'],
        '0.0,0.0',
      );
    },
  );

  test('accommodation without villages uses its taluka and area', () {
    const listing = TouristListing(
      id: 1,
      module: 'accommodations',
      name: 'Homestay',
      district: 'Koraput',
      state: 'Odisha',
      details: {'Taluka/Block': 'Jeypore'},
    );
    expect(
      listing.locationsForMap.single.mapsUri.queryParameters['query'],
      'Jeypore, Koraput, Odisha, India',
    );
  });

  const channel = MethodChannel('plugins.flutter.io/url_launcher');
  final calls = <MethodCall>[];
  var launchResult = true;
  setUp(() {
    calls.clear();
    launchResult = true;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
          calls.add(call);
          return launchResult;
        });
  });
  tearDown(
    () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null),
  );

  Future<void> pumpLocation(WidgetTester tester, TouristListing listing) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(body: ListingLocation(listing: listing)),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('location and Maps share one compact row', (tester) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await pumpLocation(
      tester,
      const TouristListing(
        id: 1,
        module: 'events',
        name: 'Event',
        villages: ['Dasmantpur'],
        district: 'Koraput',
        state: 'Odisha',
      ),
    );
    final location = tester.getRect(find.text('Dasmantpur, Koraput, Odisha'));
    final maps = tester.getRect(find.byType(FilledButton));
    expect(location.right, lessThan(maps.left));
    expect(location.center.dy, maps.center.dy);
    expect(tester.getSize(find.byType(ListingLocation)).height, 48);
    expect(maps.height, greaterThanOrEqualTo(48));
    expect(tester.takeException(), isNull);
  });

  for (final size in [const Size(320, 568), const Size(640, 320)]) {
    testWidgets('multiple villages stay clear at large text sizes on $size', (
      tester,
    ) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await pumpLocation(
        tester,
        const TouristListing(
          id: 1,
          module: 'accommodations',
          name: 'Homestay',
          villages: ['A very long village name with many words', 'Baipariguda'],
          district: 'Koraput',
          state: 'Odisha',
        ),
      );
      final count = find.text(' \u00b7 +1 village');
      final maps = find.byType(FilledButton);
      expect(count, findsOneWidget);
      expect(find.text('Koraput, Odisha'), findsOneWidget);
      expect(tester.getRect(count).right, lessThan(tester.getRect(maps).left));
      final name = tester.widget<Text>(
        find.text('A very long village name with many words'),
      );
      expect(name.overflow, TextOverflow.ellipsis);
      await tester.tap(count);
      await tester.pumpAndSettle();
      expect(find.text('Choose a location'), findsOneWidget);
      final second = find.text('Baipariguda, Koraput, Odisha');
      await tester.scrollUntilVisible(
        second,
        80,
        scrollable: find.byType(Scrollable).last,
      );
      expect(second, findsOneWidget);
      expect(calls, isEmpty);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('village count fits the existing compact location row', (
    tester,
  ) async {
    await pumpLocation(
      tester,
      const TouristListing(
        id: 1,
        module: 'tours',
        name: 'Trail',
        villages: ['Dasmantpur', 'Baipariguda', 'Kotpad'],
        district: 'Koraput',
        state: 'Odisha',
      ),
    );
    expect(find.text(' \u00b7 +2 villages'), findsOneWidget);
    expect(find.text('Dasmantpur'), findsOneWidget);
    expect(tester.getSize(find.byType(ListingLocation)).height, 48);
    await tester.tap(find.text(' \u00b7 +2 villages'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Kotpad, Koraput, Odisha'));
    await tester.pumpAndSettle();
    expect(
      Uri.parse((calls.single.arguments as Map)['url'] as String)
          .queryParameters['query'],
      'Kotpad, Koraput, Odisha, India',
    );
    expect(tester.takeException(), isNull);
  });

  for (final module in touristListingModules.keys) {
    testWidgets('$module opens its own pin and retains the village chooser', (
      tester,
    ) async {
      await pumpLocation(
        tester,
        TouristListing(
          id: 1,
          module: module,
          name: 'Listing',
          latitude: 19.125,
          longitude: 82.375,
          state: 'Odisha',
          district: 'Koraput',
          villages: const ['Dasmantpur', 'Kotpad'],
        ),
      );
      await tester.tap(find.byTooltip('Open in Maps'));
      await tester.pumpAndSettle();
      expect(
        Uri.parse((calls.single.arguments as Map)['url'] as String)
            .queryParameters['query'],
        '19.125,82.375',
      );
      expect(find.text('Choose a location'), findsNothing);

      calls.clear();
      await tester.tap(find.text(' \u00b7 +1 village'));
      await tester.pumpAndSettle();
      expect(find.text('Choose a location'), findsOneWidget);
      await tester.tap(find.text('Kotpad, Koraput, Odisha'));
      await tester.pumpAndSettle();
      expect(
        Uri.parse((calls.single.arguments as Map)['url'] as String)
            .queryParameters['query'],
        'Kotpad, Koraput, Odisha, India',
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets(
      '$module opens its location externally without requesting device location',
      (tester) async {
        await pumpLocation(
          tester,
          TouristListing(
            id: 1,
            module: module,
            name: 'Listing',
            state: 'Odisha',
            district: 'Koraput',
            villages: const ['Dasmantpur'],
          ),
        );
        await tester.tap(find.byTooltip('Open in Maps'));
        await tester.pumpAndSettle();
        expect(calls.single.method, 'launch');
        final args = calls.single.arguments as Map;
        expect(
          Uri.parse(args['url'] as String).queryParameters['query'],
          'Dasmantpur, Koraput, Odisha, India',
        );
        expect(args['useWebView'], isFalse);
        expect(find.text('Choose a location'), findsNothing);
      },
    );
  }

  testWidgets(
    'multiple locations require a choice and opening the second uses its own coordinates',
    (tester) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await pumpLocation(
        tester,
        const TouristListing(
          id: 1,
          module: 'tours',
          name: 'Trail',
          mapLocations: [
            ListingMapLocation(
              name: 'First village',
              district: 'Koraput',
              state: 'Odisha',
              latitude: 19,
              longitude: 82,
            ),
            ListingMapLocation(
              name: 'Second village',
              district: 'Koraput',
              state: 'Odisha',
              latitude: 20,
              longitude: 83,
            ),
          ],
        ),
      );
      await tester.tap(find.byTooltip('Open in Maps'));
      await tester.pumpAndSettle();
      expect(calls, isEmpty);
      expect(find.text('Choose a location'), findsOneWidget);
      final second = find.text('Second village, Koraput, Odisha');
      await tester.ensureVisible(second);
      await tester.pumpAndSettle();
      await tester.tap(second);
      await tester.pumpAndSettle();
      expect(
        Uri.parse((calls.single.arguments as Map)['url'] as String)
            .queryParameters['query'],
        '20.0,83.0',
      );
      expect(find.text('Choose a location'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('dismissing the chooser does not launch Maps', (tester) async {
    await pumpLocation(
      tester,
      const TouristListing(
        id: 1,
        module: 'tours',
        name: 'Trail',
        villages: ['First', 'Second'],
        district: 'Koraput',
        state: 'Odisha',
      ),
    );
    await tester.tap(find.byTooltip('Open in Maps'));
    await tester.pumpAndSettle();
    Navigator.of(tester.element(find.text('Choose a location'))).pop();
    await tester.pumpAndSettle();
    expect(calls, isEmpty);
  });

  testWidgets(
    'missing locations hide the map action and a failed launch shows a retry message',
    (tester) async {
      await pumpLocation(
        tester,
        const TouristListing(id: 1, module: 'events', name: 'Event'),
      );
      expect(find.byTooltip('Open in Maps'), findsNothing);
      await pumpLocation(
        tester,
        const TouristListing(
          id: 2,
          module: 'events',
          name: 'Event',
          villages: ['Dasmantpur'],
        ),
      );
      launchResult = false;
      await tester.tap(find.byTooltip('Open in Maps'));
      await tester.pumpAndSettle();
      expect(
        find.text('Could not open this link. Please try again.'),
        findsOneWidget,
      );
    },
  );
}

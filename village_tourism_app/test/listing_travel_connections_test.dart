import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:setu/models/tourist_listing.dart';
import 'package:setu/screens/listing_details/widgets/listing_travel_connections.dart';
import 'package:setu/theme/app_theme.dart';

import 'helpers/catalog_test_helpers.dart';
import 'helpers/fake_tourist_catalog_repository.dart';
import 'tourist_catalog_repository_test.dart' show publicListing;

void main() {
  test('village transport names are parsed independently and older or empty responses remain valid', () {
    final json = publicListing();
    json['villages'] = [
      {
        'id': 41,
        'name': 'Dasmantpur',
        'rail_stations': ['Koraput Railway Station'],
        'airports': ['Jeypore Airport', 'Bhubaneswar Airport'],
      },
      {
        'id': 42,
        'name': 'Kotpad',
        'rail_stations': ['Kotpad Road Railway Station'],
        'airports': null,
      },
      {'id': 43, 'name': 'No travel links'},
    ];
    final listing = TouristListing.fromJson(
      json,
      Uri.parse('https://setu.test/api/v1/'),
    );
    expect(listing.travelConnections, hasLength(2));
    expect(listing.travelConnections.first.village, 'Dasmantpur');
    expect(listing.travelConnections.first.railStations, [
      'Koraput Railway Station',
    ]);
    expect(listing.travelConnections.first.airports, [
      'Jeypore Airport',
      'Bhubaneswar Airport',
    ]);
    expect(listing.travelConnections.last.village, 'Kotpad');
    expect(listing.travelConnections.last.airports, isEmpty);
    expect(
      TouristListing.fromJson(
        publicListing(),
        Uri.parse('https://setu.test/api/v1/'),
      ).travelConnections,
      isEmpty,
    );
  });

  for (final module in touristListingModules.keys) {
    testWidgets('$module details display the village transport links', (
      tester,
    ) async {
      final listing = TouristListing(
        id: 1,
        module: module,
        name: 'Village visit',
        villages: const ['Dasmantpur'],
        travelConnections: const [
          VillageTravelConnections(
            village: 'Dasmantpur',
            railStations: ['Koraput Railway Station'],
            airports: ['Jeypore Airport'],
          ),
        ],
      );
      await pumpCatalog(
        tester,
        FakeTouristCatalogRepository(listings: [listing]),
      );
      GoRouter.of(tester.element(find.byType(Scaffold).first))
          .go('/discover/$module/1');
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('Getting there'),
        160,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      expect(find.text('Nearest railway station'), findsOneWidget);
      expect(find.text('Koraput Railway Station'), findsOneWidget);
      expect(find.text('Nearest airport'), findsOneWidget);
      expect(find.text('Jeypore Airport'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  for (final transport in ['none', 'rail', 'air']) {
    testWidgets(
      'optional travel fields show only available $transport information',
      (tester) async {
        final listing = TouristListing(
          id: 1,
          module: 'tours',
          name: 'Village visit',
          villages: const ['Dasmantpur'],
          travelConnections: [
            VillageTravelConnections(
              village: 'Dasmantpur',
              railStations: transport == 'rail'
                  ? const ['Koraput Railway Station']
                  : const [],
              airports: transport == 'air'
                  ? const ['Jeypore Airport']
                  : const [],
            ),
          ],
        );
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light,
            home: Scaffold(body: ListingTravelConnections(listing: listing)),
          ),
        );
        expect(
          find.text('Getting there'),
          transport == 'none' ? findsNothing : findsOneWidget,
        );
        expect(
          find.byIcon(Icons.train_outlined),
          transport == 'rail' ? findsOneWidget : findsNothing,
        );
        expect(
          find.byIcon(Icons.flight_outlined),
          transport == 'air' ? findsOneWidget : findsNothing,
        );
        expect(find.text('Dasmantpur'), findsNothing);
        expect(tester.takeException(), isNull);
      },
    );
  }

  for (final width in [320.0, 1024.0]) {
    testWidgets(
      'multiple villages keep their own connections and fit large text at $width',
      (tester) async {
        tester.view.physicalSize = Size(width, 850);
        tester.view.devicePixelRatio = 1;
        tester.platformDispatcher.textScaleFactorTestValue = 2;
        addTearDown(tester.view.reset);
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        const listing = TouristListing(
          id: 1,
          module: 'tours',
          name: 'Village circuit',
          villages: ['Dasmantpur', 'Kotpad', 'No travel links'],
          travelConnections: [
            VillageTravelConnections(
              village: 'Dasmantpur',
              railStations: ['Koraput Railway Station'],
              airports: [
                'Jeypore Airport',
                'Biju Patnaik International Airport, Bhubaneswar',
              ],
            ),
            VillageTravelConnections(
              village: 'Kotpad',
              railStations: ['Kotpad Road Railway Station'],
            ),
            VillageTravelConnections(village: 'No travel links'),
          ],
        );
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light,
            home: Scaffold(
              body: ListView(
                padding: const EdgeInsets.all(16),
                children: const [ListingTravelConnections(listing: listing)],
              ),
            ),
          ),
        );
        expect(find.text('Dasmantpur'), findsOneWidget);
        expect(find.text('Nearest airports'), findsOneWidget);
        expect(
          find.text(
            'Jeypore Airport, Biju Patnaik International Airport, Bhubaneswar',
          ),
          findsOneWidget,
        );
        await tester.scrollUntilVisible(
          find.text('Kotpad Road Railway Station'),
          160,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();
        expect(find.text('Kotpad'), findsOneWidget);
        expect(find.text('Kotpad Road Railway Station'), findsOneWidget);
        expect(find.text('No travel links'), findsNothing);
        expect(tester.takeException(), isNull);
      },
    );
  }
}

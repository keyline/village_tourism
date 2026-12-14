import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:setu/data/tourist_catalog_repository.dart';
import 'package:setu/models/tourist_listing.dart';
import 'package:setu/screens/listing_details/tourist_listing_details_screen.dart';
import 'package:setu/screens/listing_details/widgets/nearby_accommodations_section.dart';
import 'package:setu/widgets/tourist_listing_card.dart';
import 'package:setu/widgets/tourist_listing_preview_sheet.dart';

import 'helpers/catalog_test_helpers.dart';
import 'helpers/fake_tourist_catalog_repository.dart';
import 'tourist_catalog_repository_test.dart' show publicListing;

const stays = [
  TouristListing(
    id: 7,
    module: 'accommodations',
    name: 'Community Homestay',
    district: 'Koraput',
    state: 'Odisha',
    districtId: 42,
    stateId: 21,
    types: ['Homestay'],
  ),
  TouristListing(
    id: 8,
    module: 'accommodations',
    name: 'Village Guest House',
    district: 'Koraput',
    state: 'Odisha',
    districtId: 42,
    stateId: 21,
  ),
];

TouristListing source(String module, {int? districtId = 42}) => TouristListing(
  id: 1,
  module: module,
  name: 'Village experience',
  district: 'Koraput',
  state: 'Odisha',
  districtId: districtId,
  stateId: 21,
  villages: const ['Dasmantpur'],
  videos: const ['https://youtu.be/dQw4w9WgXcQ'],
);

Iterable<Map<String, dynamic>> stayRequests(
  FakeTouristCatalogRepository repository,
) => repository.calls.where((call) => call['module'] == 'accommodations');

Future<void> openDetails(
  WidgetTester tester,
  FakeTouristCatalogRepository repository,
  TouristListing listing,
) async {
  await pumpCatalog(tester, repository);
  GoRouter.of(tester.element(find.byType(Scaffold).first))
      .go('/discover/${listing.module}/${listing.id}');
  await tester.pumpAndSettle();
}

void main() {
  test('location IDs survive parsing and missing IDs remain unavailable', () {
    final json = publicListing();
    final listing = TouristListing.fromJson(
      json,
      Uri.parse('https://setu.test/'),
    );
    expect(listing.stateId, 21);
    expect(listing.districtId, 42);
    json['state'].remove('id');
    json['district'].remove('id');
    final older = TouristListing.fromJson(
      json,
      Uri.parse('https://setu.test/'),
    );
    expect(older.stateId, isNull);
    expect(older.districtId, isNull);
  });

  for (final module in touristListingModules.keys) {
    testWidgets(
      '$module details use their own district and exclude stays pages',
      (tester) async {
        final listing = source(module);
        final repository = FakeTouristCatalogRepository(
          listings: [listing, ...stays],
        );
        await openDetails(tester, repository, listing);
        if (module == 'accommodations') {
          expect(find.byType(NearbyAccommodationsSection), findsNothing);
          expect(stayRequests(repository), isEmpty);
          return;
        }
        expect(stayRequests(repository).single, {
          'module': 'accommodations',
          'district_id': 42,
          'state_id': 21,
          'sort': 'newest',
          'page': 1,
        });
        await tester.ensureVisible(find.byType(NearbyAccommodationsSection));
        await tester.pumpAndSettle();
        expect(find.text('Nearby accommodations'), findsOneWidget);
        expect(find.text('In Koraput district'), findsOneWidget);
        final cards = find.descendant(
          of: find.byType(NearbyAccommodationsSection),
          matching: find.byType(TouristListingCard),
        );
        expect(cards, findsNWidgets(2));
        expect(
          tester.getTopLeft(find.byType(NearbyAccommodationsSection)).dy,
          greaterThan(tester.getTopLeft(find.text('Videos')).dy),
        );
        expect(find.byKey(const Key('enquire-button')), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets('a stay without photos opens Quick View and its full details', (
    tester,
  ) async {
    final listing = source('events');
    final repository = FakeTouristCatalogRepository(
      listings: [listing, ...stays],
    );
    await openDetails(tester, repository, listing);
    await tester.ensureVisible(find.text('Community Homestay'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Community Homestay'));
    await tester.pumpAndSettle();
    expect(find.byType(TouristListingPreviewSheet), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(TouristListingPreviewSheet),
        matching: find.text('No photos available'),
      ),
      findsOneWidget,
    );
    await tester.ensureVisible(find.text('View full details'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('View full details'));
    await tester.pumpAndSettle();
    expect(find.byType(TouristListingPreviewSheet), findsNothing);
    expect(
      tester
          .widget<TouristListingDetailsScreen>(
            find.byType(TouristListingDetailsScreen).last,
          )
          .module,
      'accommodations',
    );
    expect(find.byType(NearbyAccommodationsSection), findsNothing);
    expect(stayRequests(repository), hasLength(1));
  });

  testWidgets('missing district never loads unrelated stays', (tester) async {
    final listing = source('tours', districtId: null);
    final repository = FakeTouristCatalogRepository(
      listings: [listing, ...stays],
    );
    await openDetails(tester, repository, listing);
    expect(stayRequests(repository), isEmpty);
    expect(
      find.text('Location information is unavailable for this listing.'),
      findsOneWidget,
    );
  });

  testWidgets('failed stays can be retried without reloading listing details', (
    tester,
  ) async {
    final listing = source('events');
    var attempts = 0;
    final repository = FakeTouristCatalogRepository(listings: [listing])
      ..loader = (filters, page) async {
        if (filters['module'] == 'accommodations' && attempts++ == 0) {
          throw Exception('Private network details');
        }
        return (
          items: const <TouristListing>[],
          page: page,
          lastPage: page,
          total: 0,
        );
      };
    await openDetails(tester, repository, listing);
    expect(find.text('Could not load nearby accommodations.'), findsOneWidget);
    expect(find.textContaining('Private network'), findsNothing);
    await tester.ensureVisible(find.text('Retry accommodation'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Retry accommodation'));
    await tester.pumpAndSettle();
    expect(
      find.text('No accommodations listed in this area yet.'),
      findsOneWidget,
    );
    expect(stayRequests(repository), hasLength(2));
    expect(find.byKey(const Key('enquire-button')), findsOneWidget);
  });

  testWidgets('pull to refresh updates both the listing and its nearby stays', (
    tester,
  ) async {
    final listing = source('events');
    final repository = FakeTouristCatalogRepository(
      listings: [listing, ...stays],
    );
    await openDetails(tester, repository, listing);
    expect(stayRequests(repository), hasLength(1));
    repository.listings = [listing];
    await tester.drag(find.byType(ListView).first, const Offset(0, 500));
    await tester.pumpAndSettle();
    expect(stayRequests(repository), hasLength(2));
    expect(
      find.text('No accommodations listed in this area yet.'),
      findsOneWidget,
    );
  });

  testWidgets('slow results are discarded when the details route changes', (
    tester,
  ) async {
    final listing = source('events');
    final response = Completer<TouristCatalogPage>();
    final repository =
        FakeTouristCatalogRepository(listings: [listing, ...stays])
          ..loader = (filters, page) async {
            if (filters['module'] == 'accommodations') return response.future;
            return (
              items: const <TouristListing>[],
              page: page,
              lastPage: page,
              total: 0,
            );
          };
    await pumpCatalog(tester, repository);
    final router = GoRouter.of(tester.element(find.byType(Scaffold).first));
    router.go('/discover/events/1');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(stayRequests(repository), hasLength(1));
    router.go('/discover/accommodations/7');
    await tester.pumpAndSettle();
    response.complete((items: stays, page: 1, lastPage: 1, total: 2));
    await tester.pumpAndSettle();
    expect(find.byType(NearbyAccommodationsSection), findsNothing);
    expect(tester.takeException(), isNull);
  });

  for (final size in [const Size(320, 568), const Size(640, 360)]) {
    testWidgets('nearby grid fits $size with large text and optional images', (
      tester,
    ) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final listing = source('attractions');
      final repository = FakeTouristCatalogRepository(
        listings: [listing, ...stays],
      );
      await openDetails(tester, repository, listing);
      await tester.scrollUntilVisible(
        find.text('Village Guest House'),
        120,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.tap(find.text('Village Guest House'));
      await tester.pumpAndSettle();
      expect(find.byType(TouristListingPreviewSheet), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}

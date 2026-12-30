import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:setu/data/tourist_catalog_repository.dart';
import 'package:setu/models/tourist_listing.dart';
import 'package:setu/screens/explore/widgets/jharkhand_explore_results.dart';
import 'package:setu/screens/listing_details/tourist_listing_details_screen.dart';
import 'package:setu/screens/listing_details/widgets/listing_details_content.dart';
import 'package:setu/screens/listing_details/widgets/nearby_listing_categories.dart';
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

TouristListing source(
  String module, {
  int? districtId = 42,
  double? latitude,
  double? longitude,
}) => TouristListing(
  id: 1,
  module: module,
  name: 'Village experience',
  district: 'Koraput',
  state: 'Odisha',
  districtId: districtId,
  stateId: 21,
  latitude: latitude,
  longitude: longitude,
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
  repository.calls.clear();
  GoRouter.of(tester.element(find.byType(Scaffold).first))
      .go('/discover/${listing.module}/${listing.id}');
  await tester.pumpAndSettle();
}

Future<void> pumpNearby(
  WidgetTester tester,
  FakeTouristCatalogRepository repository,
  TouristListing listing,
) async {
  await tester.pumpWidget(
    Provider<TouristCatalogRepository>.value(
      value: repository,
      child: MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: NearbyListingCategories(listing: listing),
          ),
        ),
      ),
    ),
  );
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

  for (final point in [
    (
      name: 'listing coordinates',
      latitude: 20.12,
      longitude: 85.76,
      district: 42,
    ),
    (
      name: 'zero coordinates without district',
      latitude: 0.0,
      longitude: 0.0,
      district: null,
    ),
  ]) {
    testWidgets('${point.name} search other categories by distance', (
      tester,
    ) async {
      final listing = source(
        'tours',
        districtId: point.district,
        latitude: point.latitude,
        longitude: point.longitude,
      );
      final repository = FakeTouristCatalogRepository(listings: []);
      await pumpNearby(tester, repository, listing);
      expect(repository.calls, hasLength(5));
      for (final call in repository.calls) {
        expect(call['module'], isNot('tours'));
        expect(call, {
          'module': call['module'],
          'latitude': point.latitude,
          'longitude': point.longitude,
          'radius_km': 50,
          'sort': 'nearest',
          'page': 1,
        });
      }
      expect(find.text('Within 50 km of this place'), findsNWidgets(5));
      expect(
        find.text('No accommodations listed within 50 km of this place.'),
        findsOneWidget,
      );
      expect(find.textContaining('same district'), findsNothing);
    });
  }

  for (final point in [
    (name: 'non-finite', latitude: double.nan, longitude: 85.0),
    (name: 'out-of-range', latitude: 20.0, longitude: 181.0),
    (name: 'incomplete', latitude: 20.0, longitude: null),
  ]) {
    testWidgets('${point.name} coordinates safely fall back to the district', (
      tester,
    ) async {
      final repository = FakeTouristCatalogRepository(listings: []);
      await pumpNearby(
        tester,
        repository,
        source('events', latitude: point.latitude, longitude: point.longitude),
      );
      expect(repository.calls, hasLength(5));
      for (final call in repository.calls) {
        expect(call['district_id'], 42);
        expect(call['state_id'], 21);
        expect(call['sort'], 'newest');
        expect(call.containsKey('latitude'), isFalse);
        expect(call.containsKey('longitude'), isFalse);
      }
      expect(
        find.textContaining('Showing listings in the same district'),
        findsOneWidget,
      );
    });
  }

  testWidgets(
    'nearest results retain API order and show at most four cards per category',
    (tester) async {
      final repository = FakeTouristCatalogRepository(listings: [])
        ..loader = (filters, page) async {
          final items = filters['module'] == 'accommodations'
              ? List.generate(
                  6,
                  (index) => TouristListing(
                    id: index + 10,
                    module: 'accommodations',
                    name: 'Nearby stay $index',
                    distanceKm: index + 1.0,
                  ),
                )
              : const <TouristListing>[];
          return (
            items: items,
            page: page,
            lastPage: page,
            total: items.length,
          );
        };
      await pumpNearby(
        tester,
        repository,
        source('tours', latitude: 20, longitude: 85),
      );
      final cards = find.descendant(
        of: find.byKey(const ValueKey('nearby-category-accommodations')),
        matching: find.byType(TouristListingCard),
      );
      expect(cards, findsNWidgets(4));
      expect(
        tester
            .widgetList<TouristListingCard>(cards)
            .map((card) => card.listing.name),
        ['Nearby stay 0', 'Nearby stay 1', 'Nearby stay 2', 'Nearby stay 3'],
      );
      expect(find.text('About 1.0 km away'), findsOneWidget);
      expect(find.text('Nearby stay 4'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'each category scrolls independently in one row and opens its cards',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final listing = source('tours');
      final modules = touristListingModules.keys
          .where((module) => module != 'tours')
          .toList();
      final repository = FakeTouristCatalogRepository(
        listings: [
          listing,
          for (final module in modules)
            for (var index = 0; index < 4; index++)
              TouristListing(
                id: 10 + index,
                module: module,
                name: 'Nearby $module $index',
                stateId: 21,
                districtId: 42,
              ),
        ],
      );
      await openDetails(tester, repository, listing);
      final positions = <ScrollPosition>[];
      for (final module in modules) {
        final row = find.byKey(ValueKey('nearby-category-$module-scroll'));
        await tester.ensureVisible(row);
        await tester.pumpAndSettle();
        final cards = find.descendant(
          of: row,
          matching: find.byType(TouristListingCard),
        );
        expect(cards, findsNWidgets(4));
        final viewport = tester.getRect(row);
        final secondCard = tester.getRect(cards.at(1));
        expect(secondCard.right, lessThanOrEqualTo(viewport.right));
        final photo = find.descendant(
          of: cards.first,
          matching: find.byType(AspectRatio),
        );
        final photoSize = tester.getSize(photo);
        expect(photoSize.width / photoSize.height, closeTo(16 / 9, .001));
        expect(
          tester.getTopLeft(cards.first).dy,
          closeTo(tester.getTopLeft(cards.last).dy, .01),
        );
        final scrollable = find.descendant(
          of: row,
          matching: find.byType(Scrollable),
        );
        final position = tester.state<ScrollableState>(scrollable).position;
        expect(position.axis, Axis.horizontal);
        expect(position.pixels, 0);
        expect(position.maxScrollExtent, greaterThan(0));
        final oldOffsets = positions.map((other) => other.pixels).toList();
        await tester.drag(row, const Offset(-600, 0));
        await tester.pumpAndSettle();
        expect(position.pixels, greaterThan(0));
        expect(positions.map((other) => other.pixels), oldOffsets);
        positions.add(position);
        expect(tester.takeException(), isNull);
      }
      expect(repository.calls, hasLength(5));
      await tester.ensureVisible(find.text('Nearby local-businesses 3'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Nearby local-businesses 3'));
      await tester.pumpAndSettle();
      expect(find.byType(TouristListingPreviewSheet), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  for (final width in [320.0, 390.0, 640.0]) {
    testWidgets('nearby cards match the actual Home grid at width $width', (
      tester,
    ) async {
      tester.view.physicalSize = Size(width, 960);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final listing = source('events');
      final repository = FakeTouristCatalogRepository(
        listings: [
          listing,
          for (var index = 0; index < 4; index++)
            TouristListing(
              id: 10 + index,
              module: 'local-businesses',
              name: 'Community craft business $index',
              stateId: 21,
              districtId: 42,
            ),
        ],
      );
      await pumpCatalog(tester, repository);
      await chooseCatalogLocation(tester, 'state', 'odisha');
      final homeCards = find.descendant(
        of: find.byType(JharkhandExploreResults),
        matching: find.byWidgetPredicate(
          (widget) => widget is TouristListingCard && widget.listing.id == 10,
        ),
      );
      await tester.scrollUntilVisible(
        homeCards,
        250,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      final homeSize = tester.getSize(homeCards.first);
      final homePhotoSize = tester.getSize(
        find.descendant(
          of: homeCards.first,
          matching: find.byType(AspectRatio),
        ),
      );
      GoRouter.of(tester.element(find.byType(Scaffold).first))
          .go('/discover/events/1');
      await tester.pumpAndSettle();
      final row = find.byKey(
        const ValueKey('nearby-category-local-businesses-scroll'),
      );
      await tester.ensureVisible(row);
      await tester.pumpAndSettle();
      final nearbyCard = find
          .descendant(of: row, matching: find.byType(TouristListingCard))
          .first;
      final nearbySize = tester.getSize(nearbyCard);
      final nearbyPhotoSize = tester.getSize(
        find.descendant(of: nearbyCard, matching: find.byType(AspectRatio)),
      );
      expect(nearbySize.width, closeTo(homeSize.width, .01));
      expect(nearbySize.height, closeTo(homeSize.height, .01));
      expect(nearbyPhotoSize.width, closeTo(homePhotoSize.width, .01));
      expect(nearbyPhotoSize.height, closeTo(homePhotoSize.height, .01));
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('owner previews do not load public nearby categories', (
    tester,
  ) async {
    final repository = FakeTouristCatalogRepository(listings: []);
    await tester.pumpWidget(
      Provider<TouristCatalogRepository>.value(
        value: repository,
        child: MaterialApp(
          home: Scaffold(
            body: ListingDetailsContent(
              listing: const TouristListing(
                id: 1,
                module: 'tours',
                name: 'Owner preview',
                districtId: 42,
              ),
              onRefresh: () async {},
              ownerStatus: const Text('Awaiting review'),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Awaiting review'), findsOneWidget);
    expect(find.byType(NearbyListingCategories), findsNothing);
    expect(repository.calls, isEmpty);
  });

  for (final module in touristListingModules.keys) {
    testWidgets(
      '$module details show all other categories using the listing district',
      (tester) async {
        final listing = source(module);
        final repository = FakeTouristCatalogRepository(
          listings: [
            listing,
            ...stays,
            ...catalogFixtures.where(
              (item) =>
                  item.module != module && item.module != 'accommodations',
            ),
          ],
        );
        await openDetails(tester, repository, listing);
        final modules = touristListingModules.keys
            .where((other) => other != module)
            .toSet();
        expect(repository.calls.map((call) => call['module']).toSet(), modules);
        expect(repository.calls, hasLength(5));
        for (final call in repository.calls) {
          expect(call, {
            'module': call['module'],
            'district_id': 42,
            'state_id': 21,
            'sort': 'newest',
            'page': 1,
          });
        }
        expect(find.byKey(ValueKey('nearby-category-$module')), findsNothing);
        expect(
          tester.getTopLeft(find.byType(NearbyListingCategories)).dy,
          greaterThan(tester.getTopLeft(find.text('Videos')).dy),
        );
        await tester.ensureVisible(find.byType(NearbyListingCategories));
        await tester.pumpAndSettle();
        for (final other in modules) {
          expect(
            find.text(
              'Nearby ${listingModuleLabel(other, plural: true).toLowerCase()}',
            ),
            findsOneWidget,
          );
        }
        expect(find.text('In Koraput district'), findsNWidgets(5));
        expect(
          find.text(
            'Exact location unavailable. Showing listings in the same district.',
          ),
          findsOneWidget,
        );
        final firstModule = module == 'accommodations'
            ? 'tours'
            : 'accommodations';
        final cards = find.descendant(
          of: find.byKey(ValueKey('nearby-category-$firstModule')),
          matching: find.byType(TouristListingCard),
        );
        expect(cards, findsNWidgets(firstModule == 'accommodations' ? 2 : 1));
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
    expect(
      find.byKey(const ValueKey('nearby-category-accommodations')),
      findsNothing,
    );
    expect(stayRequests(repository), hasLength(1));
  });

  testWidgets('missing district never loads unrelated stays', (tester) async {
    final listing = source('tours', districtId: null);
    final repository = FakeTouristCatalogRepository(
      listings: [listing, ...stays],
    );
    await openDetails(tester, repository, listing);
    expect(stayRequests(repository), isEmpty);
    expect(repository.calls, isEmpty);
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
    var detailLoads = 0;
    final repository = FakeTouristCatalogRepository(listings: [listing])
      ..detailLoader = (module, id) async {
        detailLoads++;
        return listing;
      }
      ..loader = (filters, page) async {
        if (filters['module'] == 'accommodations' && attempts++ == 0) {
          throw Exception('Private network details');
        }
        final items = filters['module'] == 'attractions'
            ? [catalogFixtures[1]]
            : const <TouristListing>[];
        return (items: items, page: page, lastPage: page, total: items.length);
      };
    await openDetails(tester, repository, listing);
    expect(find.text('Could not load nearby accommodations.'), findsOneWidget);
    expect(find.text('Heritage hill'), findsOneWidget);
    expect(find.textContaining('Private network'), findsNothing);
    await tester.ensureVisible(
      find.byKey(const ValueKey('nearby-accommodations-retry')),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('nearby-accommodations-retry')));
    await tester.pumpAndSettle();
    expect(
      find.text('No accommodations listed in this district yet.'),
      findsOneWidget,
    );
    expect(stayRequests(repository), hasLength(2));
    expect(repository.calls, hasLength(6));
    expect(detailLoads, 1);
    expect(find.byKey(const Key('enquire-button')), findsOneWidget);
  });

  testWidgets('pull to refresh updates the listing and all nearby categories', (
    tester,
  ) async {
    final listing = source('events');
    final repository = FakeTouristCatalogRepository(
      listings: [listing, ...stays],
    );
    await openDetails(tester, repository, listing);
    expect(stayRequests(repository), hasLength(1));
    expect(repository.calls, hasLength(5));
    repository.listings = [listing];
    await tester.drag(find.byType(ListView).first, const Offset(0, 500));
    await tester.pumpAndSettle();
    expect(stayRequests(repository), hasLength(2));
    expect(repository.calls, hasLength(10));
    expect(
      find.text('No accommodations listed in this district yet.'),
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
    expect(
      find.byKey(const ValueKey('nearby-category-accommodations')),
      findsNothing,
    );
    expect(tester.takeException(), isNull);
  });

  for (final size in [const Size(320, 568), const Size(640, 360)]) {
    testWidgets('nearby row fits $size with large text and optional images', (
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
      final row = find.byKey(
        const ValueKey('nearby-category-accommodations-scroll'),
      );
      await tester.scrollUntilVisible(
        row,
        120,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Village Guest House'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.tap(find.text('Village Guest House'));
      await tester.pumpAndSettle();
      expect(find.byType(TouristListingPreviewSheet), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}

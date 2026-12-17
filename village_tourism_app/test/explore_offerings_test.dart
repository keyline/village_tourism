import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:setu/data/tourist_catalog_repository.dart';
import 'package:setu/models/tourist_listing.dart';
import 'package:setu/providers/tourist_catalog_provider.dart';
import 'package:setu/screens/listing_details/tourist_listing_details_screen.dart';
import 'package:setu/screens/search/search_screen.dart';
import 'package:setu/widgets/tourist_listing_preview_sheet.dart';

import 'helpers/catalog_test_helpers.dart';
import 'helpers/content_test_helpers.dart';
import 'helpers/fake_location_repository.dart';
import 'helpers/fake_tourist_catalog_repository.dart';

Finder offeringText(String text) => find.descendant(
  of: find.byKey(const Key('nearby-offerings')),
  matching: find.text(text),
);

Future<void> reveal(WidgetTester tester, Finder target) async {
  await tester.scrollUntilVisible(
    target,
    150,
    scrollable: find.byType(Scrollable).first,
  );
  await tester.ensureVisible(target);
  await tester.pumpAndSettle();
}

TouristCatalogProvider providerFor(FakeTouristCatalogRepository repository) =>
    TouristCatalogProvider(
      repository,
      FakeLocationRepository(states: [contentState], villages: contentVillages),
    );

void main() {
  testWidgets(
    'offerings follow attractions and open Quick View, details and area-filtered results',
    (tester) async {
      final repository = FakeTouristCatalogRepository();
      await pumpCatalog(tester, repository);
      expect(find.text('Local offerings'), findsOneWidget);
      expect(
        tester.getTopLeft(find.text('Local offerings')).dy,
        greaterThan(tester.getTopLeft(find.text('Nearby attractions')).dy),
      );
      expect(
        tester.getTopLeft(find.text('Local offerings')).dy,
        lessThan(tester.getTopLeft(find.byKey(const Key('explore-tabs'))).dy),
      );
      await reveal(tester, offeringText('Choose area'));
      await tester.tap(offeringText('Choose area'));
      await tester.pumpAndSettle();
      await chooseCatalogLocation(tester, 'state', 'odisha');
      await chooseCatalogLocation(tester, 'district', '42');
      await tester.tap(find.byKey(const Key('catalog-show-listings')));
      await tester.pumpAndSettle();
      expect(offeringText('In Koraput'), findsOneWidget);
      final card = find.byKey(const ValueKey('nearby-offerings:1'));
      await reveal(tester, card);
      await tester.tap(card);
      await tester.pumpAndSettle();
      expect(find.byType(TouristListingPreviewSheet), findsOneWidget);
      await tester.tap(find.text('View full details'));
      await tester.pumpAndSettle();
      expect(find.byType(TouristListingDetailsScreen), findsOneWidget);
      expect(find.text('Handloom workshop'), findsWidgets);
      await tester.tap(find.byTooltip('Back'));
      await tester.pumpAndSettle();
      await reveal(tester, offeringText('View all'));
      await tester.tap(offeringText('View all'));
      await tester.pumpAndSettle();
      expect(find.byType(SearchScreen), findsOneWidget);
      final catalog = tester
          .element(find.byType(SearchScreen))
          .read<TouristCatalogProvider>();
      expect(catalog.module, 'offerings');
      expect(catalog.filters['district_id'], '42');
      expect(catalog.items.single.name, 'Handloom workshop');
      expect(find.byKey(const Key('nearby-offerings')), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  for (final width in [320.0, 1024.0]) {
    testWidgets('offerings scroll horizontally at $width with large text', (
      tester,
    ) async {
      tester.view.physicalSize = Size(width, 850);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final repository = FakeTouristCatalogRepository(
        listings: [
          ...catalogFixtures,
          for (var id = 101; id <= 103; id++)
            TouristListing(
              id: id,
              module: 'offerings',
              name: 'Village craft and community workshop $id',
              villages: const ['Dasmantpur'],
              state: 'Odisha',
              district: 'Koraput',
              types: const ['Handloom'],
            ),
        ],
      );
      await pumpCatalog(tester, repository);
      await chooseCatalogLocation(tester, 'state', 'odisha');
      await chooseCatalogLocation(tester, 'district', '42');
      await chooseCatalogLocation(tester, 'village', '41');
      final first = find.byKey(const ValueKey('nearby-offerings:101'));
      final third = find.byKey(const ValueKey('nearby-offerings:103'));
      await reveal(tester, first);
      expect(tester.getRect(first).top, tester.getRect(third).top);
      expect(tester.getSize(first).height, tester.getSize(third).height);
      final carousel = find.byKey(const Key('nearby-offerings-scroll'));
      final scrollable = find.descendant(
        of: carousel,
        matching: find.byType(Scrollable),
      );
      final position = tester.state<ScrollableState>(scrollable).position;
      if (position.maxScrollExtent > 0) {
        expect(third.hitTestable(), findsNothing);
        await tester.drag(carousel, const Offset(-600, 0));
        await tester.pumpAndSettle();
        expect(position.pixels, greaterThan(0));
      }
      expect(third.hitTestable(), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets(
    'empty and failed offerings keep attractions usable and retry independently',
    (tester) async {
      final repository = FakeTouristCatalogRepository();
      await pumpCatalog(tester, repository);
      await chooseCatalogLocation(tester, 'state', 'odisha');
      await chooseCatalogLocation(tester, 'district', '42');
      await chooseCatalogLocation(tester, 'village', '41');
      await reveal(
        tester,
        offeringText('No offerings listed in Dasmantpur yet.'),
      );
      expect(
        offeringText('No offerings listed in Dasmantpur yet.'),
        findsOneWidget,
      );
      final catalog = tester
          .element(find.byType(Scaffold).first)
          .read<TouristCatalogProvider>();
      repository.loader = (_, _) async => throw Exception('Offline');
      await catalog.loadNearbyListings('offerings', force: true);
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('nearby-attractions:1')),
        findsOneWidget,
      );
      expect(offeringText('Retry offerings'), findsOneWidget);
      final attractionCalls = repository.calls
          .where((call) => call['module'] == 'attractions')
          .length;
      repository.loader = null;
      await reveal(tester, offeringText('Retry offerings'));
      await tester.tap(offeringText('Retry offerings'));
      await tester.pumpAndSettle();
      expect(offeringText('Retry offerings'), findsNothing);
      expect(
        offeringText('No offerings listed in Dasmantpur yet.'),
        findsOneWidget,
      );
      expect(
        repository.calls
            .where((call) => call['module'] == 'attractions')
            .length,
        attractionCalls,
      );
      expect(tester.takeException(), isNull);
    },
  );

  test('offerings follow location, ignore experience filters and refresh once per area', () async {
    final repository = FakeTouristCatalogRepository();
    final catalog = providerFor(repository);
    addTearDown(catalog.dispose);
    await catalog.start();
    await catalog.loadNearbyListings('offerings');
    expect(catalog.nearbyListings('offerings').items, isEmpty);
    expect(repository.calls, hasLength(3));
    await catalog.selectState('odisha');
    await catalog.selectDistrict('42');
    await catalog.selectVillage('42');
    await catalog.loadNearbyListings('offerings');
    expect(
      catalog.nearbyListings('offerings').items.single.name,
      'Handloom workshop',
    );
    final count = repository.calls
        .where((call) => call['module'] == 'offerings')
        .length;
    await catalog.setQuery('craft');
    await catalog.setModule('tours');
    await catalog.setSort('name');
    expect(
      repository.calls.where((call) => call['module'] == 'offerings'),
      hasLength(count),
    );
    await catalog.refreshDiscovery();
    final calls = repository.calls.where(
      (call) => call['module'] == 'offerings',
    );
    expect(calls, hasLength(count + 1));
    expect(calls.last, {
      'module': 'offerings',
      'sort': 'newest',
      'state_id': 21,
      'district_id': '42',
      'village_id': '42',
      'page': 1,
    });
    await catalog.reset();
    expect(catalog.nearbyListings('offerings').items, hasLength(1));
    expect(catalog.nearbyListings('offerings').total, 1);
    expect(catalog.directory.state?.id, 'odisha');
    expect(catalog.directory.village, isNull);
    expect(catalog.nearbyListings('offerings').isLoading, isFalse);
  });

  test('old offerings cannot replace a newly selected area or finish after disposal', () async {
    final repository = FakeTouristCatalogRepository();
    final catalog = providerFor(repository);
    await catalog.start();
    await catalog.selectState('odisha');
    await catalog.loadNearbyListings('offerings');
    final pending = Completer<TouristCatalogPage>();
    repository.loader = (filters, _) async {
      if (filters['module'] == 'offerings' && filters['village_id'] == '41') {
        return pending.future;
      }
      return (items: <TouristListing>[], total: 0, page: 1, lastPage: 1);
    };
    await catalog.selectVillage('41');
    final oldArea = catalog.loadNearbyListings('offerings');
    expect(catalog.nearbyListings('offerings').isLoading, isTrue);
    await catalog.selectVillage('42');
    pending.complete((
      items: [catalogFixtures[4]],
      total: 1,
      page: 1,
      lastPage: 1,
    ));
    await oldArea;
    expect(catalog.nearbyListings('offerings').items, isEmpty);
    expect(catalog.nearbyListings('offerings').isLoading, isFalse);
    final disposed = Completer<TouristCatalogPage>();
    repository.loader = (_, _) => disposed.future;
    final request = catalog.loadNearbyListings('offerings', force: true);
    catalog.dispose();
    disposed.complete((
      items: [catalogFixtures[4]],
      total: 1,
      page: 1,
      lastPage: 1,
    ));
    await request;
    expect(catalog.nearbyListings('offerings').items, isEmpty);
  });
}

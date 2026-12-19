import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:setu/data/demo_listings.dart';
import 'package:setu/data/demo_locations.dart';
import 'package:setu/models/listing.dart';
import 'package:setu/providers/tourist_catalog_provider.dart';
import 'package:setu/screens/search/search_screen.dart';

import 'helpers/catalog_test_helpers.dart';
import 'helpers/fake_tourist_catalog_repository.dart';

void main() {
  test(
    'search combines words, descriptions, category, location and listing type',
    () {
      expect(
        filterListings(query: '  ODISHA \n ARTISTS  PAINTED ')
            .map((listing) => listing.id),
        ['pattachitra'],
      );
      expect(
        filterListings(
          query: 'Pipili handmade',
          state: odishaState,
          village: pipiliVillage,
          type: ListingType.product,
          category: 'Handicrafts',
        ).map((listing) => listing.id),
        ['pipili-applique'],
      );
      expect(
        filterListings(state: odishaState, category: 'Handicrafts'),
        hasLength(2),
      );
      expect(
        filterListings(state: jharkhandState, category: 'Handicrafts'),
        isEmpty,
      );
      expect(
        filterListings(state: odishaState, village: malutiVillage),
        isEmpty,
      );
      expect(filterListings(category: 'Unavailable category'), isEmpty);
      expect(filterListings(query: ' \n '), hasLength(demoListings.length));
    },
  );

  test(
    'categories follow state and type and nearest-first uses listing distances',
    () {
      expect(listingCategories(state: odishaState), [
        'Handicrafts',
        'Music & dance',
      ]);
      expect(
        listingCategories(state: jharkhandState, type: ListingType.event),
        ['Art & culture'],
      );
      final sorted = filterListings(state: jharkhandState, nearestFirst: true);
      expect(sorted.map((listing) => listing.id), [
        'heritage-walk',
        'paitkar-workshop',
        'homestay',
      ]);
      expect(filterListings(state: jharkhandState).first.id, 'homestay');
    },
  );

  testWidgets(
    'keyboard Search opens scoped results and Back preserves the query',
    (tester) async {
      await pumpCatalog(tester, FakeTouristCatalogRepository());
      await searchCatalog(tester, 'craft trail');
      await tester.testTextInput.receiveAction(TextInputAction.search);
      await tester.pumpAndSettle();
      expect(find.byType(SearchScreen), findsOneWidget);
      expect(find.text('1 listing'), findsOneWidget);
      await tester.tap(find.byTooltip('Back'));
      await tester.pumpAndSettle();
      expect(
        tester.widget<TextField>(find.byType(TextField)).controller!.text,
        'craft trail',
      );
    },
  );

  testWidgets(
    'opening search preserves the selected module and actual name sorting',
    (tester) async {
      await pumpCatalog(tester, FakeTouristCatalogRepository());
      await chooseCatalogModule(tester, 'Tours');
      await tester.pumpAndSettle();
      expect(find.byTooltip('Browse villages'), findsNothing);
      expect(find.byTooltip('Sort listings'), findsNothing);
      expect(find.byTooltip('Clear filters'), findsNothing);
      await tester.tap(find.byTooltip('Filters'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byType(DropdownButtonFormField<String>));
      await tester.tap(find.byType(DropdownButtonFormField<String>));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Name (A-Z)').last);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('catalog-show-listings')));
      await tester.pumpAndSettle();
      await tester.showKeyboard(find.byType(TextField));
      await tester.testTextInput.receiveAction(TextInputAction.search);
      await tester.pumpAndSettle();
      final catalog = tester
          .element(find.byType(SearchScreen))
          .read<TouristCatalogProvider>();
      expect(catalog.module, 'tours');
      expect(catalog.sort, 'name');
    },
  );

  testWidgets(
    'module and master-type search combine without a listing-category dropdown',
    (tester) async {
      await pumpCatalog(tester, FakeTouristCatalogRepository());
      await searchCatalog(tester, 'Basketry');
      await chooseCatalogModule(tester, 'Local businesses');
      await tester.pumpAndSettle();
      expect(find.text('1 listing'), findsOneWidget);
      await chooseCatalogModule(tester, 'Tours');
      await tester.pumpAndSettle();
      expect(find.text('0 listings'), findsOneWidget);
      expect(find.text('Category'), findsNothing);
    },
  );

  testWidgets(
    'changing state clears district and village while retaining the search',
    (tester) async {
      await pumpCatalog(tester, FakeTouristCatalogRepository());
      await chooseCatalogLocation(tester, 'state', 'odisha');
      await chooseCatalogLocation(tester, 'district', '42');
      await chooseCatalogLocation(tester, 'village', '41');
      await searchCatalog(tester, 'craft');
      await chooseCatalogLocation(tester, 'state', 'jharkhand');
      await tester.tap(find.byTooltip('Filters'));
      await tester.pumpAndSettle();
      expect(find.widgetWithText(ListTile, 'All districts'), findsOneWidget);
      expect(find.widgetWithText(ListTile, 'All villages'), findsOneWidget);
      await tester.tap(find.byKey(const Key('catalog-show-listings')));
      await tester.pumpAndSettle();
      expect(
        tester.widget<TextField>(find.byType(TextField)).controller!.text,
        'craft',
      );
    },
  );

  testWidgets('empty results can reset all search and location filters', (
    tester,
  ) async {
    await pumpCatalog(tester, FakeTouristCatalogRepository());
    await searchCatalog(tester, 'missing');
    expect(find.text('No listings found'), findsOneWidget);
    await tester.tap(find.byTooltip('Filters'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Clear all'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('catalog-show-listings')));
    await tester.pumpAndSettle();
    await revealCatalogTabs(tester);
    expect(catalogTabLabel('Experiences'), findsOneWidget);
  });

  for (final path in [
    '/search?q=craft&module=tours',
    '/search?module=unknown',
  ]) {
    testWidgets('direct link $path safely filters the public feed', (
      tester,
    ) async {
      await pumpCatalog(tester, FakeTouristCatalogRepository());
      GoRouter.of(tester.element(find.byType(Scaffold).first)).go(path);
      await tester.pumpAndSettle();
      expect(find.byType(SearchScreen), findsOneWidget);
      expect(
        find.text(path.contains('unknown') ? '6 listings' : '1 listing'),
        findsOneWidget,
      );
      await tester.tap(find.byTooltip('Back'));
      await tester.pumpAndSettle();
      expect(find.byType(SearchScreen), findsNothing);
      if (path.contains('unknown')) {
        await revealCatalogTabs(tester);
        expect(catalogTabLabel('Experiences'), findsOneWidget);
        expect(find.byKey(const ValueKey('attractions:1')), findsNothing);
      }
    });
  }

  for (final size in [
    const Size(320, 700),
    const Size(390, 844),
    const Size(1024, 768),
  ]) {
    testWidgets('database search fits $size with keyboard and enlarged text', (
      tester,
    ) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await pumpCatalog(tester, FakeTouristCatalogRepository());
      GoRouter.of(tester.element(find.byType(Scaffold).first))
          .go('/search?q=craft');
      await tester.pumpAndSettle();
      await tester.showKeyboard(find.byType(TextField));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  }
}

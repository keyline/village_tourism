import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:setu/data/demo_attractions.dart';
import 'package:setu/data/demo_listings.dart';
import 'package:setu/data/demo_locations.dart';
import 'package:setu/models/listing.dart';
import 'package:setu/providers/tourist_catalog_provider.dart';
import 'package:setu/screens/explore/widgets/catalog_filters_sheet.dart';
import 'package:setu/widgets/tourist_listing_card.dart';

import 'helpers/catalog_test_helpers.dart';
import 'helpers/fake_tourist_catalog_repository.dart';

void main() {
  test('nearby attractions follow the selected state and village', () {
    expect(
      nearbyAttractions().map((attraction) => attraction.state).toSet(),
      tourismStates.toSet(),
    );
    expect(
      nearbyAttractions(state: odishaState)
          .map((attraction) => attraction.state),
      everyElement(odishaState),
    );
    expect(
      nearbyAttractions(
        state: jharkhandState,
        village: malutiVillage,
      ).map((attraction) => attraction.name),
      ['Massanjore Dam'],
    );
    expect(
      nearbyAttractions(state: odishaState, village: malutiVillage),
      isEmpty,
    );
    for (final state in tourismStates) {
      for (final village in villagesForState(state.id)) {
        expect(nearbyAttractions(state: state, village: village), isNotEmpty);
      }
    }
  });

  test('discovery combines keyword, village and listing type', () {
    final results = filterListings(
      query: '  HANDICRAFTS  ',
      village: pipiliVillage,
      type: ListingType.product,
    );

    expect(results.map((listing) => listing.id), ['pipili-applique']);
    expect(
      filterListings(village: pipiliVillage, type: ListingType.event),
      isEmpty,
    );
    expect(filterListings(query: 'not-a-village'), isEmpty);
    expect(filterListings(), hasLength(6));
  });

  test('state discovery combines with search, village and listing type', () {
    for (final state in tourismStates) {
      expect(filterListings(state: state), hasLength(3));
      expect(
        filterListings(query: '  ${state.label.toUpperCase()}  '),
        filterListings(state: state),
      );
    }
    expect(
      filterListings(
        state: jharkhandState,
        type: ListingType.event,
      ).map((listing) => listing.id),
      ['paitkar-workshop'],
    );
    expect(
      filterListings(state: odishaState, village: amadubiVillage),
      isEmpty,
    );
  });

  for (final state in ['jharkhand', 'odisha']) {
    testWidgets(
      '$state categories stay full width with a swipe hint and scroll indicator',
      (tester) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = const Size(320, 844);
        tester.platformDispatcher.textScaleFactorTestValue = 1.5;
        addTearDown(tester.view.reset);
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        final repository = FakeTouristCatalogRepository();
        await pumpCatalog(tester, repository);
        await chooseCatalogLocation(tester, 'state', state);
        final strip = find.byKey(const PageStorageKey('catalog-modules'));
        final indicator = find.byKey(
          const Key('catalog-category-scroll-indicator'),
        );
        final hint = find.byKey(const Key('catalog-category-swipe-hint'));
        final catalog = tester.element(strip).read<TouristCatalogProvider>();
        final scrollbar = tester.widget<RawScrollbar>(indicator);
        final position = tester
            .state<ScrollableState>(
              find
                  .descendant(of: strip, matching: find.byType(Scrollable))
                  .first,
            )
            .position;
        expect(hint.hitTestable(), findsOneWidget);
        expect(find.byTooltip('More categories'), findsNothing);
        expect(find.byTooltip('Previous categories'), findsNothing);
        expect(tester.getSize(strip).width, tester.getSize(indicator).width);
        expect(scrollbar.thumbVisibility, isTrue);
        expect(scrollbar.controller!.position, same(position));
        final requests = repository.calls.length;
        await tester.drag(strip, const Offset(-180, 0));
        await tester.pumpAndSettle();
        expect(position.pixels, greaterThan(0));
        expect(catalog.module, isNull);
        expect(repository.calls.length, requests);
        await tester.drag(strip, const Offset(-1400, 0));
        await tester.pumpAndSettle();
        expect(position.pixels, closeTo(position.maxScrollExtent, 1));
        await tester.tap(find.widgetWithText(ChoiceChip, 'Local businesses'));
        await tester.pumpAndSettle();
        expect(catalog.module, 'local-businesses');
        expect(repository.calls.last['module'], 'local-businesses');
        await tester.drag(strip, const Offset(1400, 0));
        await tester.pumpAndSettle();
        expect(position.pixels, closeTo(0, 1));
        await tester.tap(find.widgetWithText(ChoiceChip, 'All'));
        await tester.pumpAndSettle();
        expect(catalog.module, isNull);
        final narrowViewport = position.viewportDimension;
        tester.view.physicalSize = const Size(1400, 1000);
        await tester.pumpAndSettle();
        expect(position.viewportDimension, greaterThan(narrowViewport));
        expect(
          position.pixels,
          inInclusiveRange(position.minScrollExtent, position.maxScrollExtent),
        );
        tester.view.physicalSize = const Size(320, 844);
        await tester.pumpAndSettle();
        expect(hint.hitTestable(), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets('module filters follow the search field and show approved data', (
    tester,
  ) async {
    await pumpCatalog(tester, FakeTouristCatalogRepository());
    expect(
      tester.getBottomLeft(find.byType(TextField)).dy,
      lessThan(tester.getTopLeft(find.widgetWithText(ChoiceChip, 'Tours')).dy),
    );
    await revealCatalogTabs(tester);
    expect(catalogTabLabel('Experiences'), findsOneWidget);
    tester
        .state<ScrollableState>(find.byType(Scrollable).first)
        .position
        .jumpTo(0);
    await tester.pumpAndSettle();
    expect(find.text('Nearby Attraction'), findsNothing);
  });

  testWidgets('compact filters keep the results button fixed at the bottom', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 650);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await pumpCatalog(tester, FakeTouristCatalogRepository());
    await searchCatalog(tester, 'craft');
    await tester.tap(find.byTooltip('Filters'));
    await tester.pumpAndSettle();
    final footer = find.byKey(const Key('catalog-show-listings'));
    final bottom = tester.getBottomLeft(footer).dy;
    expect(bottom, greaterThan(600));
    expect(bottom, lessThanOrEqualTo(650));
    expect(
      tester
          .widget<ListTile>(find.byKey(const Key('catalog-district')))
          .enabled,
      isFalse,
    );
    await chooseCatalogLocation(tester, 'state', 'odisha');
    await tester.drag(find.byType(ListView).last, const Offset(0, -250));
    await tester.pumpAndSettle();
    expect(tester.getBottomLeft(footer).dy, bottom);
    await tester.tap(footer);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('catalog-state')), findsNothing);
    expect(
      tester.widget<TextField>(find.byType(TextField)).controller!.text,
      'craft',
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('compact filters fit their content and scroll on short screens', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    for (final size in [
      const Size(390, 844),
      const Size(320, 568),
      const Size(640, 360),
    ]) {
      tester.view.physicalSize = size;
      await pumpCatalog(tester, FakeTouristCatalogRepository());
      await tester.tap(find.byTooltip('Filters'));
      await tester.pumpAndSettle();
      final sheet = find.byType(CatalogFiltersSheet);
      if (size.height == 844) {
        expect(tester.getSize(sheet).height, lessThan(size.height * .7));
      }
      final footer = find.byKey(const Key('catalog-show-listings'));
      final footerPosition = tester.getTopLeft(footer);
      expect(tester.getBottomLeft(footer).dy, lessThanOrEqualTo(size.height));
      await tester.scrollUntilVisible(
        find.byType(DropdownButtonFormField<String>),
        120,
        scrollable: find.descendant(
          of: sheet,
          matching: find.byType(Scrollable),
        ),
      );
      expect(tester.getTopLeft(footer), footerPosition);
      await tester.tap(footer);
      await tester.pumpAndSettle();
      expect(sheet, findsNothing);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpAndSettle();
    }
  });

  testWidgets(
    'state district and village selections combine and clear child filters',
    (tester) async {
      await pumpCatalog(tester, FakeTouristCatalogRepository());
      await chooseCatalogLocation(tester, 'state', 'odisha');
      await chooseCatalogLocation(tester, 'district', '42');
      await chooseCatalogLocation(tester, 'village', '41');
      await revealCatalogTabs(tester);
      expect(catalogTabLabel('Experiences'), findsOneWidget);
      tester
          .state<ScrollableState>(find.byType(Scrollable).first)
          .position
          .jumpTo(0);
      await tester.pumpAndSettle();
      await chooseCatalogLocation(tester, 'state', 'jharkhand');
      final catalog = tester
          .element(find.byType(Scaffold).first)
          .read<TouristCatalogProvider>();
      expect(catalog.directory.district, isNull);
      expect(catalog.directory.village, isNull);
      await revealCatalogTabs(tester);
      expect(catalogTabLabel('Experiences'), findsOneWidget);
      tester
          .state<ScrollableState>(find.byType(Scrollable).first)
          .position
          .jumpTo(0);
      await tester.pumpAndSettle();
    },
  );

  testWidgets('empty search can clear filters and recover all listings', (
    tester,
  ) async {
    await pumpCatalog(tester, FakeTouristCatalogRepository());
    await searchCatalog(tester, 'missing village');
    expect(find.text('No listings found'), findsOneWidget);
    await tester.tap(find.byTooltip('Filters'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Clear all'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('catalog-show-listings')));
    await tester.pumpAndSettle();
    await revealCatalogTabs(tester);
    expect(catalogTabLabel('Experiences'), findsOneWidget);
    tester
        .state<ScrollableState>(find.byType(Scrollable).first)
        .position
        .jumpTo(0);
    await tester.pumpAndSettle();
    expect(
      tester.widget<TextField>(find.byType(TextField)).controller!.text,
      isEmpty,
    );
  });

  testWidgets('module selection combines with village filters', (tester) async {
    await pumpCatalog(tester, FakeTouristCatalogRepository());
    await chooseCatalogLocation(tester, 'state', 'odisha');
    await chooseCatalogLocation(tester, 'district', '42');
    await chooseCatalogLocation(tester, 'village', '41');
    await chooseCatalogModule(tester, 'Events');
    await tester.pumpAndSettle();
    expect(find.text('0 listings'), findsOneWidget);
    expect(find.byType(TouristListingCard), findsNothing);
  });

  testWidgets(
    'a listing opens fresh public details and Back restores results',
    (tester) async {
      await pumpCatalog(tester, FakeTouristCatalogRepository());
      await searchCatalog(tester, 'Sabai');
      await tester.scrollUntilVisible(
        find.byType(TouristListingCard),
        160,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.byType(TouristListingCard));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('View full details'));
      await tester.tap(find.text('View full details'));
      await tester.pumpAndSettle();
      expect(find.text('Handwoven baskets made locally.'), findsOneWidget);
      await tester.tap(find.byTooltip('Back'));
      await tester.pumpAndSettle();
      expect(
        tester.widget<TextField>(find.byType(TextField)).controller!.text,
        'Sabai',
      );
    },
  );

  testWidgets(
    'name sorting uses actual listing names without fabricated distances',
    (tester) async {
      await pumpCatalog(tester, FakeTouristCatalogRepository());
      await tester.tap(find.byTooltip('Filters'));
      await tester.pumpAndSettle();
      final sort = find.byKey(const ValueKey('catalog-sort-newest'));
      await tester.scrollUntilVisible(
        sort,
        160,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.pumpAndSettle();
      await tester.ensureVisible(sort);
      await tester.pumpAndSettle();
      await tester.tap(sort);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Name (A-Z)').last);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('catalog-show-listings')));
      await tester.pumpAndSettle();
      final catalog = tester
          .element(find.byType(Scaffold).first)
          .read<TouristCatalogProvider>();
      expect(catalog.items.first.name, 'Kotpad Craft Trail');
      expect(find.textContaining('km away'), findsNothing);
    },
  );

  testWidgets('bottom navigation preserves discovery query and module', (
    tester,
  ) async {
    await pumpCatalog(tester, FakeTouristCatalogRepository());
    await searchCatalog(tester, 'craft');
    await chooseCatalogModule(tester, 'Tours');
    await tester.pumpAndSettle();
    await tester.tap(find.text('My Activity'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Home'));
    await tester.pumpAndSettle();
    expect(
      tester.widget<TextField>(find.byType(TextField)).controller!.text,
      'craft',
    );
    expect(
      tester
          .widget<ChoiceChip>(find.widgetWithText(ChoiceChip, 'Tours'))
          .selected,
      isTrue,
    );
  });

  for (final width in [320.0, 390.0, 1024.0]) {
    testWidgets('database discovery fits ${width}px width and large text', (
      tester,
    ) async {
      tester.view.physicalSize = Size(width, 850);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await pumpCatalog(tester, FakeTouristCatalogRepository());
      await tester.fling(
        find.byType(CustomScrollView).first,
        const Offset(0, -700),
        1000,
      );
      await tester.pumpAndSettle();
      final cards = find.byType(TouristListingCard);
      expect(cards.evaluate().length, greaterThanOrEqualTo(2));
      final first = tester.getRect(cards.at(0));
      final second = tester.getRect(cards.at(1));
      expect(first.top, closeTo(second.top, 1));
      expect(first.height, closeTo(second.height, 1));
      expect(second.left, greaterThan(first.right));
      expect(first.height, lessThan(280));
      final image = find.descendant(
        of: cards.first,
        matching: find.byType(AspectRatio),
      );
      final title = find.descendant(
        of: cards.first,
        matching: find.text(
          tester.widget<TouristListingCard>(cards.first).listing.name,
        ),
      );
      expect(tester.getRect(image).bottom, lessThan(tester.getRect(title).top));
      expect(tester.takeException(), isNull);
    });
  }
}

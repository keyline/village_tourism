import 'helpers/fake_villager_content_repository.dart';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:setu/app.dart';
import 'package:setu/data/demo_listings.dart';
import 'package:setu/data/demo_locations.dart';
import 'package:setu/models/listing.dart';
import 'package:setu/screens/listing_details/listing_details_screen.dart';
import 'package:setu/screens/search/search_screen.dart';
import 'package:setu/widgets/listing_card.dart';
import 'package:setu/widgets/listing_preview_sheet.dart';
import 'package:setu/widgets/location_bar.dart';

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
    'keyboard Search opens scoped results and Back preserves the Explore query',
    (tester) async {
      await tester.pumpWidget(
        TourismApp(contentRepository: FakeVillagerContentRepository()),
      );
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'applique');
      await tester.testTextInput.receiveAction(TextInputAction.search);
      await tester.pumpAndSettle();
      expect(find.byType(SearchScreen), findsOneWidget);
      expect(find.text('1 experience to explore'), findsOneWidget);
      expect(
        tester.widget<TextField>(find.byType(TextField)).controller!.text,
        'applique',
      );
      await tester.tap(find.byTooltip('Back'));
      await tester.pumpAndSettle();
      expect(find.byType(SearchScreen), findsNothing);
      expect(
        tester.widget<TextField>(find.byType(TextField)).controller!.text,
        'applique',
      );
    },
  );

  testWidgets('opening search preserves the Explore type and sorting', (
    tester,
  ) async {
    await tester.pumpWidget(
      TourismApp(contentRepository: FakeVillagerContentRepository()),
    );
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Events'),
      150,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Events'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Local favourites'),
      100,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Local favourites'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.byTooltip('Open search results'),
      -150,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Open search results'));
    await tester.pumpAndSettle();
    final screen = find.byType(SearchScreen);
    expect(screen, findsOneWidget);
    expect(find.text('Nearest first'), findsOneWidget);
    expect(find.text('1 experience to explore'), findsOneWidget);
    final uri = GoRouterState.of(tester.element(screen)).uri;
    expect(uri.queryParameters['type'], 'event');
    expect(uri.queryParameters['sort'], 'nearest');
  });

  testWidgets('category and type combine and clear incompatible selections', (
    tester,
  ) async {
    tester.platformDispatcher.defaultRouteNameTestValue = '/search';
    addTearDown(tester.platformDispatcher.clearDefaultRouteNameTestValue);
    await tester.pumpWidget(
      TourismApp(contentRepository: FakeVillagerContentRepository()),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Category'));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(ChoiceChip, 'Homestays'), findsNothing);
    await tester.tap(find.widgetWithText(ChoiceChip, 'Handicrafts'));
    await tester.pumpAndSettle();
    expect(find.text('2 experiences to explore'), findsOneWidget);
    expect(find.widgetWithText(InputChip, 'Handicrafts'), findsOneWidget);
    await tester.ensureVisible(find.text('Events'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Events'));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(InputChip, 'Handicrafts'), findsNothing);
    expect(find.text('1 experience to explore'), findsOneWidget);
    await tester.tap(find.text('Category'));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(ChoiceChip, 'Handicrafts'), findsNothing);
    expect(find.widgetWithText(ChoiceChip, 'Music & dance'), findsOneWidget);
    await tester.tap(find.byTooltip('Close category picker'));
    await tester.pumpAndSettle();
  });

  testWidgets(
    'changing state clears stale filters and nearest results open details directly',
    (tester) async {
      tester.platformDispatcher.defaultRouteNameTestValue =
          '/search?q=applique';
      addTearDown(tester.platformDispatcher.clearDefaultRouteNameTestValue);
      await tester.pumpWidget(
        TourismApp(contentRepository: FakeVillagerContentRepository()),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Category'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(ChoiceChip, 'Handicrafts'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('state-picker')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('location-option-jharkhand')));
      await tester.pumpAndSettle();
      expect(
        tester.widget<TextField>(find.byType(TextField)).controller!.text,
        isEmpty,
      );
      expect(find.byType(InputChip), findsNothing);
      expect(find.text('3 experiences to explore'), findsOneWidget);
      await tester.tap(find.text('Local favourites'));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.byType(ListingCard).first,
        100,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      expect(
        tester.widget<ListingCard>(find.byType(ListingCard).first).listing.id,
        'heritage-walk',
      );
      final scrollPosition = tester
          .state<ScrollableState>(find.byType(Scrollable).first)
          .position;
      final savedOffset = scrollPosition.pixels;
      await tester.tap(find.byType(ListingCard).first);
      await tester.pumpAndSettle();
      final screen = find.byType(ListingDetailsScreen);
      expect(screen, findsOneWidget);
      expect(find.byType(ListingPreviewSheet), findsNothing);
      expect(
        GoRouterState.of(tester.element(screen)).uri.path,
        '/listings/heritage-walk',
      );
      await tester.tap(find.byTooltip('Back'));
      await tester.pumpAndSettle();
      expect(find.byType(SearchScreen), findsOneWidget);
      expect(scrollPosition.pixels, closeTo(savedOffset, 0.1));
      expect(find.text('Nearest first'), findsOneWidget);
    },
  );

  testWidgets('empty results reset within the selected state', (tester) async {
    tester.platformDispatcher.defaultRouteNameTestValue = '/search';
    addTearDown(tester.platformDispatcher.clearDefaultRouteNameTestValue);
    await tester.pumpWidget(
      TourismApp(contentRepository: FakeVillagerContentRepository()),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('state-picker')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('location-option-jharkhand')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('village-picker')));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ListTile, 'Maluti'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'no-such-experience');
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Explore all listings'),
      100,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    expect(find.text('A different path, perhaps?'), findsOneWidget);
    await tester.tap(find.text('Explore all listings'));
    await tester.pumpAndSettle();
    expect(find.text('3 experiences to explore'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.byType(LocationBar),
      -100,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    final location = tester.widget<LocationBar>(find.byType(LocationBar));
    expect(location.state.id, jharkhandState.id);
    expect(location.village, isNull);
  });

  for (final route in [
    '/search?q=handmade&type=product',
    '/search?type=unknown',
  ]) {
    testWidgets('direct link $route handles query and recovers to Explore', (
      tester,
    ) async {
      tester.platformDispatcher.defaultRouteNameTestValue = route;
      addTearDown(tester.platformDispatcher.clearDefaultRouteNameTestValue);
      await tester.pumpWidget(
        TourismApp(contentRepository: FakeVillagerContentRepository()),
      );
      await tester.pumpAndSettle();
      expect(find.byType(SearchScreen), findsOneWidget);
      expect(
        find.text(
          route.contains('unknown')
              ? '3 experiences to explore'
              : '2 experiences to explore',
        ),
        findsOneWidget,
      );
      await tester.tap(find.byTooltip('Back'));
      await tester.pumpAndSettle();
      expect(find.byType(SearchScreen), findsNothing);
      expect(find.byTooltip('Open search results'), findsOneWidget);
    });
  }

  for (final size in [
    const Size(320, 700),
    const Size(390, 844),
    const Size(1024, 768),
  ]) {
    testWidgets('search fits $size with enlarged text and keyboard', (
      tester,
    ) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.defaultRouteNameTestValue = '/search';
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetViewInsets);
      addTearDown(tester.platformDispatcher.clearDefaultRouteNameTestValue);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await tester.pumpWidget(
        TourismApp(contentRepository: FakeVillagerContentRepository()),
      );
      await tester.pumpAndSettle();
      tester.view.viewInsets = const FakeViewPadding(bottom: 280);
      await tester.enterText(find.byType(TextField), 'handmade');
      await tester.pumpAndSettle();
      await tester.testTextInput.receiveAction(TextInputAction.search);
      tester.view.resetViewInsets();
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('Category'),
        100,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Category'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(ChoiceChip, 'Handicrafts'));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.byType(ListingCard).first,
        100,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  }
}

import 'helpers/fake_villager_content_repository.dart';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:setu/app.dart';
import 'package:setu/data/demo_attractions.dart';
import 'package:setu/data/demo_listings.dart';
import 'package:setu/widgets/listing_preview_sheet.dart';
import 'package:setu/data/demo_locations.dart';
import 'package:setu/models/listing.dart';
import 'package:setu/screens/explore/widgets/nearby_attractions_section.dart';
import 'package:setu/screens/explore/widgets/village_hero.dart';
import 'package:setu/widgets/listing_card.dart';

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

  testWidgets(
    'nearby attractions sit below the banner and scroll horizontally',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        TourismApp(contentRepository: FakeVillagerContentRepository()),
      );
      await tester.pumpAndSettle();
      final section = find.byType(NearbyAttractionsSection);
      expect(
        tester.getBottomLeft(find.byType(VillageHero)).dy,
        lessThan(tester.getTopLeft(section).dy),
      );
      expect(
        tester.getBottomLeft(section).dy,
        lessThan(tester.getTopLeft(find.text('Find your kind of escape')).dy),
      );
      await tester.ensureVisible(section);
      await tester.pumpAndSettle();
      final carousel = find.descendant(
        of: section,
        matching: find.byType(SingleChildScrollView),
      );
      final firstPosition = tester
          .getTopLeft(find.text('Konark Sun Temple'))
          .dx;
      await tester.drag(carousel, const Offset(-300, 0));
      await tester.pumpAndSettle();
      expect(
        tester.getTopLeft(find.text('Konark Sun Temple')).dx,
        lessThan(firstPosition),
      );
      expect(tester.takeException(), isNull);
    },
  );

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

  testWidgets(
    'state and village controls apply independently and reset within a state',
    (tester) async {
      await tester.pumpWidget(
        TourismApp(contentRepository: FakeVillagerContentRepository()),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('state-picker')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('location-option-jharkhand')));
      await tester.pumpAndSettle();
      expect(
        find.text('Discover Jharkhand.\nMeet the makers. Feel the rhythm.'),
        findsOneWidget,
      );
      await tester.tap(find.byKey(const Key('village-picker')));
      await tester.pumpAndSettle();
      expect(find.widgetWithText(ListTile, 'Pipili'), findsNothing);
      await tester.tap(find.widgetWithText(ListTile, 'Amadubi'));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('2 experiences to explore'),
        150,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Reset'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Reset'));
      await tester.pumpAndSettle();
      expect(find.text('Worth the detour'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.byKey(const Key('state-picker')),
        -150,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      expect(find.text('Jharkhand'), findsOneWidget);
      expect(find.text('All villages'), findsOneWidget);
    },
  );

  testWidgets('search has an empty state and can reset all discoveries', (
    tester,
  ) async {
    await tester.pumpWidget(
      TourismApp(contentRepository: FakeVillagerContentRepository()),
    );
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'not-a-village');
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.text('A different path, perhaps?'),
      150,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('A different path, perhaps?'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Reset'),
      -100,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Reset'));
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.byType(TextField),
      -150,
      scrollable: find.byType(Scrollable).first,
    );
    expect(
      tester.widget<TextField>(find.byType(TextField)).controller!.text,
      isEmpty,
    );
    await tester.scrollUntilVisible(
      find.text('Worth the detour'),
      150,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Worth the detour'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'village selection and listing types filter the visible results',
    (tester) async {
      await tester.pumpWidget(
        TourismApp(contentRepository: FakeVillagerContentRepository()),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('village-picker')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Pipili'));
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.text('1 experience to explore'),
        150,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('1 experience to explore'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Events'),
        -100,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Events'));
      await tester.pumpAndSettle();

      expect(find.text('0 experiences to explore'), findsOneWidget);
      expect(find.text('A different path, perhaps?'), findsOneWidget);
    },
  );

  testWidgets('listing opens a dismissible preview', (tester) async {
    await tester.pumpWidget(
      TourismApp(contentRepository: FakeVillagerContentRepository()),
    );
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'applique');
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Pipili applique, made by hand'),
      150,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Pipili applique, made by hand'));
    await tester.pumpAndSettle();

    expect(find.byType(ListingPreviewSheet), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Hosted by Pipili Craft Collective'),
      100,
      scrollable: find.byType(Scrollable).last,
    );
    expect(find.text('Hosted by Pipili Craft Collective'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.byTooltip('Close preview'),
      -100,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.tap(find.byTooltip('Close preview'));
    await tester.pumpAndSettle();
    expect(find.text('Hosted by Pipili Craft Collective'), findsNothing);
  });

  testWidgets('nearest-first orders discoveries by sample distance', (
    tester,
  ) async {
    await tester.pumpWidget(
      TourismApp(contentRepository: FakeVillagerContentRepository()),
    );
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Local favourites'),
      150,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Local favourites'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.byType(ListingCard).first, 100);

    expect(find.text('Nearest first'), findsOneWidget);
    expect(
      tester.widget<ListingCard>(find.byType(ListingCard).first).listing.id,
      'pipili-applique',
    );
  });

  testWidgets('bottom navigation preserves discovery state', (tester) async {
    await tester.pumpWidget(
      TourismApp(contentRepository: FakeVillagerContentRepository()),
    );
    await tester.pumpAndSettle();
    final router =
        tester.widget<MaterialApp>(find.byType(MaterialApp)).routerConfig!
            as GoRouter;
    expect(router.routeInformationProvider.value.uri.path, '/explore');
    await tester.enterText(find.byType(TextField), 'applique');
    await tester.pumpAndSettle();
    await tester.tap(find.text('My Activity'));
    await tester.pumpAndSettle();
    expect(find.text('Make room for a new story'), findsOneWidget);
    expect(router.routeInformationProvider.value.uri.path, '/activity');
    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();
    expect(find.text('Welcome, traveller'), findsOneWidget);
    expect(router.routeInformationProvider.value.uri.path, '/profile');
    await tester.tap(find.text('Explore'));
    await tester.pumpAndSettle();
    expect(
      tester.widget<TextField>(find.byType(TextField)).controller!.text,
      'applique',
    );
    await tester.scrollUntilVisible(
      find.text('1 experience to explore'),
      150,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('1 experience to explore'), findsOneWidget);
    expect(router.routeInformationProvider.value.uri.path, '/explore');

    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Explore villages'));
    await tester.pumpAndSettle();
    expect(router.routeInformationProvider.value.uri.path, '/explore');
    await tester.scrollUntilVisible(
      find.byType(TextField),
      -150,
      scrollable: find.byType(Scrollable).first,
    );
    expect(
      tester.widget<TextField>(find.byType(TextField)).controller!.text,
      'applique',
    );
  });

  for (final entry in {
    '/activity': 'Make room for a new story',
    '/profile': 'Welcome, traveller',
  }.entries) {
    testWidgets('opens directly at ${entry.key} with the correct active tab', (
      tester,
    ) async {
      tester.platformDispatcher.defaultRouteNameTestValue = entry.key;
      addTearDown(tester.platformDispatcher.clearDefaultRouteNameTestValue);
      await tester.pumpWidget(
        TourismApp(contentRepository: FakeVillagerContentRepository()),
      );
      await tester.pumpAndSettle();

      expect(find.text(entry.value), findsOneWidget);
      expect(
        tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex,
        entry.key == '/activity' ? 1 : 2,
      );
      await tester.tap(find.text('Explore villages'));
      await tester.pumpAndSettle();
      expect(find.byType(TextField), findsOneWidget);
      expect(
        tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex,
        0,
      );
    });
  }

  testWidgets('unknown routes recover to Explore and root redirects there', (
    tester,
  ) async {
    tester.platformDispatcher.defaultRouteNameTestValue = '/missing';
    addTearDown(tester.platformDispatcher.clearDefaultRouteNameTestValue);
    await tester.pumpWidget(
      TourismApp(contentRepository: FakeVillagerContentRepository()),
    );
    await tester.pumpAndSettle();

    expect(find.text('Page not found'), findsOneWidget);
    await tester.tap(find.text('Explore villages'));
    await tester.pumpAndSettle();
    expect(find.byType(TextField), findsOneWidget);

    final router =
        tester.widget<MaterialApp>(find.byType(MaterialApp)).routerConfig!
            as GoRouter;
    router.go('/');
    await tester.pumpAndSettle();
    expect(router.routeInformationProvider.value.uri.path, '/explore');
    expect(find.byType(TextField), findsOneWidget);
  });

  for (final size in [
    const Size(320, 700),
    const Size(390, 844),
    const Size(1024, 768),
  ]) {
    testWidgets('Explore fits ${size.width.toInt()}px width and large text', (
      tester,
    ) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      for (final scale in [1.0, 2.0]) {
        await tester.pumpWidget(
          TourismApp(
            contentRepository: FakeVillagerContentRepository(),
            key: ValueKey(scale),
          ),
        );
        await tester.pumpAndSettle();
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        await tester.tap(find.byKey(const Key('state-picker')));
        await tester.pumpAndSettle();
        await tester.tap(
          find.byKey(const ValueKey('location-option-jharkhand')),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('village-picker')));
        await tester.pumpAndSettle();
        await tester.scrollUntilVisible(
          find.widgetWithText(ListTile, 'Maluti'),
          150,
          scrollable: find.byType(Scrollable).last,
        );
        await tester.pumpAndSettle();
        await tester.tap(find.widgetWithText(ListTile, 'Maluti'));
        await tester.pumpAndSettle();
        expect(find.text('Jharkhand'), findsOneWidget);
        expect(tester.takeException(), isNull);
        await tester.tap(find.byKey(const Key('village-picker')));
        await tester.pumpAndSettle();
        await tester.tap(find.widgetWithText(ListTile, 'All villages'));
        await tester.pumpAndSettle();

        await tester.drag(
          find.byType(CustomScrollView).first,
          const Offset(0, -600),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        await tester.drag(
          find.byType(CustomScrollView).first,
          const Offset(0, -1000),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      }
    });
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:setu/models/tourist_listing.dart';
import 'package:setu/providers/tourist_catalog_provider.dart';
import 'package:setu/screens/explore/widgets/tourist_catalog_view.dart';

import 'helpers/catalog_test_helpers.dart';
import 'helpers/fake_tourist_catalog_repository.dart';
import 'listing_coordinates_test.dart' show FakeGps;

Future<void> _reveal(WidgetTester tester, Finder finder) async {
  tester
      .state<ScrollableState>(
        find
            .byWidgetPredicate(
              (widget) =>
                  widget is Scrollable &&
                  axisDirectionToAxis(widget.axisDirection) == Axis.vertical,
            )
            .last,
      )
      .position
      .jumpTo(0);
  await tester.pumpAndSettle();
  await tester.scrollUntilVisible(
    finder,
    140,
    scrollable: find
        .byWidgetPredicate(
          (widget) =>
              widget is Scrollable &&
              axisDirectionToAxis(widget.axisDirection) == Axis.vertical,
        )
        .last,
  );
  await tester.pumpAndSettle();
}

Future<void> _chooseMode(WidgetTester tester, String key) async {
  final row = find.byKey(const Key('discovery-location'));
  await _reveal(tester, row);
  await tester.tap(row);
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(Key(key)));
  await tester.pumpAndSettle();
}

void main() {
  for (final state in ['odisha', 'jharkhand']) {
    testWidgets(
      '$state Near me fits small screens and View all keeps its distance mode',
      (tester) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = const Size(320, 700);
        tester.platformDispatcher.textScaleFactorTestValue = 1.5;
        addTearDown(tester.view.reset);
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        final original = GeolocatorPlatform.instance;
        final gps = FakeGps();
        GeolocatorPlatform.instance = gps;
        addTearDown(() => GeolocatorPlatform.instance = original);
        final repository = FakeTouristCatalogRepository();
        await pumpCatalog(tester, repository);
        await chooseCatalogLocation(tester, 'state', state);
        expect(gps.calls, isEmpty);
        repository.loader = (filters, page) async {
          final module =
              filters['module'] as String? ??
              switch (filters['explore_tab']) {
                'accommodation' => 'accommodations',
                'events' => 'events',
                _ => 'tours',
              };
          return (
            items: [
              TouristListing(
                id: page,
                module: module,
                name: 'Local discovery',
                distanceKm: filters['sort'] == 'nearest' ? 2.3 : null,
              ),
            ],
            page: page,
            lastPage: 2,
            total: 2,
          );
        };
        await _chooseMode(tester, 'discovery-near-me');
        await tester.pumpAndSettle();
        final provider = tester
            .element(find.byType(TouristCatalogView).first)
            .read<TouristCatalogProvider>();
        expect(provider.nearMe, isTrue);
        expect(gps.calls.where((call) => call == 'position'), hasLength(1));
        expect(provider.items.single.distanceKm, 2.3);
        for (final tab in [
          ExploreTab.accommodation,
          ExploreTab.events,
          ExploreTab.experience,
        ]) {
          await _reveal(tester, find.byKey(const Key('explore-tabs')));
          await tester.tap(
            find.bySemanticsLabel(RegExp('^${RegExp.escape(tab.label)}')),
          );
          await tester.pumpAndSettle();
          expect(provider.exploreTab, tab);
          expect(provider.items.single.module, switch (tab) {
            ExploreTab.accommodation => 'accommodations',
            ExploreTab.events => 'events',
            ExploreTab.experience => 'tours',
          });
          expect(provider.items.single.distanceKm, 2.3);
          expect(provider.filters['radius_km'], 50);
          expect(tester.takeException(), isNull);
        }
        final viewAll = find.byKey(const Key('nearby-attractions-view-all'));
        await _reveal(tester, viewAll);
        await tester.tap(viewAll);
        await tester.pumpAndSettle();
        expect(provider.filters['sort'], 'nearest');
        expect(provider.filters['radius_km'], 50);
        expect(provider.filters['module'], 'attractions');
        expect(provider.filters.containsKey('latitude'), isTrue);
        expect(find.textContaining('Within 50 km'), findsWidgets);
        expect(find.text('About 2.3 km away'), findsWidgets);
        expect(tester.takeException(), isNull);
        await _reveal(tester, find.text('Load more'));
        await tester.tap(find.text('Load more'));
        await tester.pumpAndSettle();
        expect(provider.items, hasLength(2));
        expect(repository.calls.last['sort'], 'nearest');
        final router = GoRouter.of(
          tester.element(find.byType(TouristCatalogView).last),
        );
        router.pop();
        await tester.pumpAndSettle();
        expect(provider.sort, 'nearest');
        expect(provider.nearMe, isTrue);
        expect(tester.takeException(), isNull);
        expect(provider.module, isNull);
        await _chooseMode(tester, 'discovery-selected-area');
        await tester.pumpAndSettle();
        expect(provider.nearMe, isFalse);
        expect(provider.filters.containsKey('latitude'), isFalse);
      },
    );
  }

  testWidgets(
    'location sheet can be cancelled without GPS and Change opens the existing area filters',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 568);
      tester.platformDispatcher.textScaleFactorTestValue = 1.8;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final original = GeolocatorPlatform.instance;
      final gps = FakeGps();
      GeolocatorPlatform.instance = gps;
      addTearDown(() => GeolocatorPlatform.instance = original);
      await pumpCatalog(tester, FakeTouristCatalogRepository());
      await chooseCatalogLocation(tester, 'state', 'odisha');
      final row = find.byKey(const Key('discovery-location'));
      await _reveal(tester, row);
      await tester.tap(row);
      await tester.pumpAndSettle();
      expect(
        find.text('Applies to attractions, offerings and Explore.'),
        findsOneWidget,
      );
      await tester.tap(find.byTooltip('Close selection'));
      await tester.pumpAndSettle();
      expect(gps.calls, isEmpty);
      await _chooseMode(tester, 'discovery-change-area');
      expect(find.byKey(const Key('catalog-state')), findsOneWidget);
      expect(gps.calls, isEmpty);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'regional fallback View all avoids nearby filters and GPS failure keeps browsing available',
    (tester) async {
      final original = GeolocatorPlatform.instance;
      final gps = FakeGps();
      GeolocatorPlatform.instance = gps;
      addTearDown(() => GeolocatorPlatform.instance = original);
      final repository = FakeTouristCatalogRepository();
      await pumpCatalog(tester, repository);
      await chooseCatalogLocation(tester, 'state', 'odisha');
      repository.loader = (filters, page) async => (
        items: filters['sort'] == 'nearest'
            ? const <TouristListing>[]
            : [catalogFixtures[1]],
        page: 1,
        lastPage: 1,
        total: filters['sort'] == 'nearest' ? 0 : 1,
      );
      gps.permission = LocationPermission.deniedForever;
      await _chooseMode(tester, 'discovery-near-me');
      await tester.pumpAndSettle();
      expect(
        find.textContaining('Could not get your location'),
        findsOneWidget,
      );
      gps.permission = LocationPermission.whileInUse;
      await _chooseMode(tester, 'discovery-near-me');
      await tester.pumpAndSettle();
      expect(find.textContaining('No nearby matches'), findsWidgets);
      final viewAll = find.byKey(const Key('nearby-attractions-view-all'));
      await _reveal(tester, viewAll);
      await tester.tap(viewAll);
      await tester.pumpAndSettle();
      final provider = tester
          .element(find.byType(TouristCatalogView).last)
          .read<TouristCatalogProvider>();
      expect(provider.filters.containsKey('latitude'), isFalse);
      expect(provider.sort, 'newest');
      expect(tester.takeException(), isNull);
      GoRouter.of(tester.element(find.byType(TouristCatalogView).last)).pop();
      await tester.pumpAndSettle();
      expect(provider.module, isNull);
      tester
          .state<ScrollableState>(
            find
                .byWidgetPredicate(
                  (widget) =>
                      widget is Scrollable &&
                      axisDirectionToAxis(widget.axisDirection) ==
                          Axis.vertical,
                )
                .first,
          )
          .position
          .jumpTo(0);
      await tester.pumpAndSettle();
      await _reveal(tester, find.byKey(const Key('discovery-location')));
      expect(find.byKey(const Key('discovery-location')), findsOneWidget);
    },
  );
}

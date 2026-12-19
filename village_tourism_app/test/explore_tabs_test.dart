import 'dart:async';

import 'package:flutter/material.dart';

import 'helpers/artwork_helpers.dart';

import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:setu/data/tourist_catalog_repository.dart';
import 'package:setu/models/tourist_listing.dart';
import 'package:setu/providers/tourist_catalog_provider.dart';
import 'package:setu/screens/explore/widgets/explore_listing_tabs.dart';
import 'package:setu/screens/explore/widgets/jharkhand_explore_results.dart';
import 'package:setu/screens/listing_details/tourist_listing_details_screen.dart';
import 'package:setu/theme/app_theme.dart';
import 'package:setu/theme/heritage_theme.dart';
import 'package:setu/widgets/tourist_listing_card.dart';

import 'helpers/catalog_test_helpers.dart';
import 'helpers/content_test_helpers.dart';
import 'helpers/fake_location_repository.dart';
import 'helpers/fake_tourist_catalog_repository.dart';

TouristCatalogProvider catalogFor(FakeTouristCatalogRepository repository) =>
    TouristCatalogProvider(
      repository,
      FakeLocationRepository(states: [contentState], villages: contentVillages),
    );

Future<void> selectTab(WidgetTester tester, ExploreTab tab) async {
  final verticalScroll = find.byWidgetPredicate(
    (widget) =>
        widget is Scrollable &&
        axisDirectionToAxis(widget.axisDirection) == Axis.vertical,
  );
  if (verticalScroll.evaluate().isNotEmpty) {
    await tester.scrollUntilVisible(
      find.byType(ExploreListingTabs),
      200,
      scrollable: verticalScroll.first,
    );
  }
  final target = find.byKey(Key('explore-tab-${tab.name}'));
  await tester.ensureVisible(target);
  await tester.pumpAndSettle();
  await tester.tap(target);
  await tester.pumpAndSettle();
}

void main() {
  for (final state in ['odisha', 'jharkhand']) {
    for (final textScale in [1.0, 2.0]) {
      testWidgets(
        '$state Explore tabs are transparent inline and stay readable when pinned at text scale $textScale',
        (tester) async {
          tester.view.physicalSize = const Size(390, 844);
          tester.view.devicePixelRatio = 1;
          tester.platformDispatcher.textScaleFactorTestValue = textScale;
          addTearDown(tester.view.reset);
          addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
          final fixtures = FakeTouristCatalogRepository(
            listings: [
              for (final module in ['tours', 'events'])
                for (var index = 1; index <= 24; index++)
                  TouristListing(
                    id: index,
                    module: module,
                    name: '$module $index',
                    state: state == 'odisha' ? 'Odisha' : 'Jharkhand',
                    district: 'Koraput',
                  ),
            ],
          );
          final repository = FakeTouristCatalogRepository()
            ..loader = (filters, page) => fixtures.fetchListings(
              filters: {...filters, 'state_id': '21'},
              page: page,
            );
          await pumpCatalog(tester, repository);
          await chooseCatalogLocation(tester, 'state', state);
          final background = find.byKey(const Key('explore-tabs-background'));
          final tabs = find.byType(ExploreListingTabs);
          final scrollable = find.byType(Scrollable).first;
          final position = tester.state<ScrollableState>(scrollable).position;
          for (
            var attempt = 0;
            background.evaluate().isEmpty && attempt < 20;
            attempt++
          ) {
            await tester.drag(scrollable, const Offset(0, -150));
            await tester.pumpAndSettle();
          }
          final inlineOffset = position.pixels;
          expect(
            tester.widget<HeritagePaper>(background).backgroundColor,
            Colors.transparent,
          );
          expect(tester.widget<HeritagePaper>(background).showPattern, isFalse);
          await tester.scrollUntilVisible(tabs, 200, scrollable: scrollable);
          position.jumpTo(position.pixels + 300);
          await tester.pumpAndSettle();
          final viewport = find
              .ancestor(of: tabs, matching: find.byType(Viewport))
              .first;
          final pinnedTop = tester.getTopLeft(viewport).dy;
          expect(tester.getTopLeft(tabs).dy, closeTo(pinnedTop, .01));
          expect(tester.widget<HeritagePaper>(background).showPattern, isTrue);
          expect(
            tester
                .widget<Material>(
                  find
                      .descendant(
                        of: background,
                        matching: find.byType(Material),
                      )
                      .first,
                )
                .color,
            HeritageIdentity.of(tester.element(tabs)).backgroundColor,
          );
          position.jumpTo(position.pixels + 200);
          await tester.pumpAndSettle();
          expect(tester.getTopLeft(tabs).dy, closeTo(pinnedTop, .01));
          await selectTab(tester, ExploreTab.events);
          expect(tester.getTopLeft(tabs).dy, closeTo(pinnedTop, .01));
          expect(
            tester.element(tabs).read<TouristCatalogProvider>().exploreTab,
            ExploreTab.events,
          );
          position.jumpTo(inlineOffset);
          await tester.pumpAndSettle();
          expect(
            tester.widget<HeritagePaper>(background).backgroundColor,
            Colors.transparent,
          );
          expect(tester.takeException(), isNull);
        },
      );
    }
  }

  for (final reducedMotion in [false, true]) {
    testWidgets(
      'Jharkhand tabs follow XD timing and reduced motion $reducedMotion',
      (tester) async {
        var selected = ExploreTab.experience;
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightFor(
              JharkhandColors.primary,
              background: JharkhandColors.background,
            ),
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context)
                  .copyWith(disableAnimations: reducedMotion),
              child: child!,
            ),
            home: HeritageIdentity(
              region: HeritageRegion.jharkhand,
              child: Scaffold(
                body: Align(
                  alignment: Alignment.topLeft,
                  child: SizedBox(
                    width: 391,
                    height: 96,
                    child: StatefulBuilder(
                      builder: (context, setState) => ExploreListingTabs(
                        selected: selected,
                        totals: {for (final tab in ExploreTab.values) tab: 0},
                        onSelected: (tab) => setState(() => selected = tab),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.ensureVisible(find.byKey(const Key('explore-tab-events')));
        await tester.pumpAndSettle();
        final indicator = find.byKey(const Key('explore-tab-indicator'));
        final start = tester.getTopLeft(indicator).dx;
        final label = catalogTabLabel('Events');
        final initialLabelY = tester.getTopLeft(label).dy;
        await tester.tap(find.byKey(const Key('explore-tab-events')));
        await tester.pump();
        final animation = tester.widget<AnimatedPositioned>(indicator);
        expect(animation.curve, Curves.easeOut);
        expect(
          animation.duration,
          reducedMotion ? Duration.zero : const Duration(milliseconds: 300),
        );
        final end =
            animation.left! +
            tester
                .getTopLeft(
                  find.descendant(
                    of: find.byType(ExploreListingTabs),
                    matching: find.byType(Stack),
                  ),
                )
                .dx;
        if (!reducedMotion) {
          expect(tester.getTopLeft(indicator).dx, closeTo(start, .01));
          await tester.pump(const Duration(milliseconds: 150));
          expect(
            tester.getTopLeft(indicator).dx,
            greaterThan((start + end) / 2),
          );
          expect(tester.getTopLeft(indicator).dx, lessThan(end));
          await tester.pump(const Duration(milliseconds: 150));
        }
        expect(selected, ExploreTab.events);
        expect(tester.getTopLeft(indicator).dx, closeTo(end, .01));
        expect(tester.getTopLeft(label).dy, closeTo(initialLabelY - 3, .01));
        expect(
          tester.getSize(indicator).width,
          closeTo(tester.getSize(label).width, .01),
        );
        expect(
          tester.widget<Text>(label).style!.color,
          JharkhandColors.primary,
        );
        await tester.ensureVisible(
          find.byKey(const Key('explore-tab-experience')),
        );
        await tester.tap(find.byKey(const Key('explore-tab-experience')));
        await tester.pump(const Duration(milliseconds: 80));
        await tester.ensureVisible(
          find.byKey(const Key('explore-tab-accommodation')),
        );
        await tester.tap(find.byKey(const Key('explore-tab-accommodation')));
        await tester.pumpAndSettle();
        expect(selected, ExploreTab.accommodation);
        expect(tester.takeException(), isNull);
      },
    );
  }

  for (final largeText in [false, true]) {
    testWidgets(
      'Jharkhand results animate into the XD empty card with large text $largeText',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        final repository = FakeTouristCatalogRepository()
          ..listings.removeWhere((listing) => listing.module == 'events');
        final catalog = catalogFor(repository);
        addTearDown(catalog.dispose);
        await catalog.start();
        await catalog.selectState('odisha');
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightFor(
              JharkhandColors.primary,
              background: JharkhandColors.background,
            ),
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context).copyWith(
                textScaler: TextScaler.linear(largeText ? 2 : 1),
                disableAnimations: largeText,
              ),
              child: child!,
            ),
            home: HeritageIdentity(
              region: HeritageRegion.jharkhand,
              child: ChangeNotifierProvider.value(
                value: catalog,
                child: Scaffold(
                  body: CustomScrollView(
                    slivers: [const JharkhandExploreResults()],
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.byType(TouristListingCard), findsWidgets);
        await catalog.selectExploreTab(ExploreTab.events);
        await tester.pump();
        final message = find.text('No events available at the moment');
        if (!largeText) {
          await tester.pump(const Duration(milliseconds: 150));
          final fade = tester.widget<FadeTransition>(
            find
                .ancestor(of: message, matching: find.byType(FadeTransition))
                .first,
          );
          expect(fade.opacity.value, greaterThan(0));
          expect(fade.opacity.value, lessThan(1));
        }
        await tester.pumpAndSettle();
        expect(message, findsOneWidget);
        expect(find.byType(TouristListingCard), findsNothing);
        expect(
          artworkAsset('assets/images/xd-jharkhand-empty-events.svg'),
          findsOneWidget,
        );
        final card = find.byKey(const Key('explore-empty-card'));
        final decoration =
            tester
                    .widget<Container>(
                      find
                          .descendant(
                            of: card,
                            matching: find.byType(Container),
                          )
                          .first,
                    )
                    .decoration!
                as BoxDecoration;
        expect(decoration.color, Colors.white);
        expect((decoration.border! as Border).top.color, JharkhandColors.gold);
        expect(
          tester.getSize(card).height,
          greaterThanOrEqualTo(83 * tester.getSize(card).width / 391 - .01),
        );
        expect(find.text('Clear filters'), findsNothing);
        expect(catalog.directory.state?.id, 'odisha');
        repository.loader = (_, _) async => throw Exception('Offline');
        await catalog.refresh();
        await tester.pumpAndSettle();
        expect(message, findsNothing);
        expect(find.text('Retry'), findsOneWidget);
        repository.loader = null;
        await tester.tap(find.text('Retry'));
        await tester.pumpAndSettle();
        expect(message, findsOneWidget);
        await catalog.selectExploreTab(ExploreTab.experience);
        await tester.pumpAndSettle();
        expect(find.byType(TouristListingCard), findsWidgets);
        expect(find.byKey(const Key('explore-empty-card')), findsNothing);
        expect(tester.takeException(), isNull);
      },
    );
  }

  test(
    'tabs preserve area and sort while Search still includes all modules',
    () async {
      final catalog = catalogFor(FakeTouristCatalogRepository());
      addTearDown(catalog.dispose);
      await catalog.start();
      expect(catalog.items.map((item) => item.module).toSet(), {
        'tours',
        'local-businesses',
      });
      await catalog.selectState('odisha');
      await catalog.selectDistrict('42');
      await catalog.setSort('name');
      for (final entry in {
        ExploreTab.accommodation: 'accommodations',
        ExploreTab.events: 'events',
      }.entries) {
        await catalog.selectExploreTab(entry.key);
        expect(catalog.items.single.module, entry.value);
        expect(catalog.filters, {
          'explore_tab': entry.key.name,
          'state_id': 21,
          'district_id': '42',
          'sort': 'name',
        });
      }
      await catalog.enterSearch();
      expect(catalog.total, 6);
      expect(catalog.filters, isNot(contains('explore_tab')));
      await catalog.leaveSearch();
      expect(catalog.items.single.module, 'events');
      await catalog.selectVillage('41');
      expect(catalog.total, 0);
      await catalog.selectExploreTab(ExploreTab.experience);
      expect(catalog.filters['village_id'], '41');
      expect(catalog.sort, 'name');
      expect(catalog.items.map((item) => item.module).toSet(), {
        'tours',
        'local-businesses',
      });
    },
  );

  test('tab switching reuses prefetched pages and keeps pagination', () async {
    final repository = FakeTouristCatalogRepository(
      listings: [
        ...catalogFixtures,
        const TouristListing(
          id: 2,
          module: 'tours',
          name: 'Second tour',
          state: 'Odisha',
          district: 'Koraput',
        ),
      ],
    )..pageSize = 1;
    final catalog = catalogFor(repository);
    addTearDown(catalog.dispose);
    await catalog.start();
    expect(catalog.exploreTotals, {
      ExploreTab.experience: 3,
      ExploreTab.accommodation: 1,
      ExploreTab.events: 1,
    });
    expect(repository.calls, hasLength(3));
    await catalog.loadMore();
    expect(catalog.items, hasLength(2));
    final requests = repository.calls.length;
    for (final tab in [
      ExploreTab.accommodation,
      ExploreTab.events,
      ExploreTab.experience,
    ]) {
      final change = catalog.selectExploreTab(tab);
      expect(catalog.isLoading, isFalse);
      await change;
    }
    expect(repository.calls, hasLength(requests));
    expect(catalog.items, hasLength(2));
    await catalog.loadMore();
    expect(catalog.items, hasLength(3));
    expect(repository.calls.last['page'], 3);
    repository.listings.removeWhere((item) => item.module == 'events');
    final refresh = catalog.refreshDiscovery();
    expect(catalog.exploreTotals, isEmpty);
    await refresh;
    expect(catalog.items, hasLength(1));
    expect(catalog.exploreTotals[ExploreTab.events], 0);
    expect(repository.calls, hasLength(requests + 4));
    final beforeSort = repository.calls.length;
    await catalog.setSort('name');
    expect(repository.calls.skip(beforeSort), hasLength(3));
    expect(
      repository.calls.skip(beforeSort).every((call) => call['sort'] == 'name'),
      isTrue,
    );
    await catalog.selectExploreTab(ExploreTab.accommodation);
    expect(repository.calls, hasLength(beforeSort + 3));
  });

  test('rapid switching shares requests and late tab responses only update their own counts', () async {
    final repository = FakeTouristCatalogRepository();
    final fallback = FakeTouristCatalogRepository();
    final pending = {
      ExploreTab.accommodation: Completer<TouristCatalogPage>(),
      ExploreTab.events: Completer<TouristCatalogPage>(),
    };
    repository.loader = (filters, page) {
      final tab = pending.keys
          .where((tab) => tab.name == filters['explore_tab'])
          .firstOrNull;
      return tab == null
          ? fallback.fetchListings(filters: filters, page: page)
          : pending[tab]!.future;
    };
    final catalog = catalogFor(repository);
    addTearDown(catalog.dispose);
    await catalog.start();
    final accommodation = catalog.selectExploreTab(ExploreTab.accommodation);
    final events = catalog.selectExploreTab(ExploreTab.events);
    await catalog.selectExploreTab(ExploreTab.experience);
    expect(catalog.isLoading, isFalse);
    expect(catalog.items, hasLength(2));
    expect(repository.calls, hasLength(3));
    for (final tab in pending.keys) {
      pending[tab]!.complete(
        await fallback.fetchListings(filters: {'explore_tab': tab.name}),
      );
    }
    await Future.wait([accommodation, events]);
    expect(catalog.exploreTab, ExploreTab.experience);
    expect(catalog.items, hasLength(2));
    expect(catalog.exploreTotals, hasLength(3));
    expect(catalog.error, isNull);
    expect(repository.calls, hasLength(3));
  });

  test('area changes discard all old pages and counts including late background responses', () async {
    final repository = FakeTouristCatalogRepository();
    final catalog = catalogFor(repository);
    addTearDown(catalog.dispose);
    await catalog.start();
    await catalog.selectState('odisha');
    await catalog.selectDistrict('42');
    final fallback = FakeTouristCatalogRepository();
    final pending = {
      for (final tab in ExploreTab.values)
        tab.name: Completer<TouristCatalogPage>(),
    };
    repository.loader = (filters, page) => filters['village_id'] == '41'
        ? pending[filters['explore_tab']]!.future
        : fallback.fetchListings(filters: filters, page: page);
    final older = catalog.selectVillage('41');
    expect(catalog.exploreTotals, isEmpty);
    await catalog.selectVillage('42');
    expect(catalog.exploreTotals, {
      ExploreTab.experience: 0,
      ExploreTab.accommodation: 0,
      ExploreTab.events: 1,
    });
    for (final request in pending.values) {
      request.complete((
        items: catalogFixtures,
        total: 999,
        page: 1,
        lastPage: 1,
      ));
    }
    await older;
    expect(catalog.items, isEmpty);
    expect(catalog.exploreTotals[ExploreTab.accommodation], 0);
    expect(catalog.exploreTotals.values, isNot(contains(999)));
    final requests = repository.calls.length;
    await catalog.selectExploreTab(ExploreTab.events);
    expect(catalog.items.single.module, 'events');
    expect(repository.calls, hasLength(requests));
  });

  test('failed background tabs retry independently and disposal ignores pending counts', () async {
    final repository = FakeTouristCatalogRepository();
    final fallback = FakeTouristCatalogRepository();
    repository.loader = (filters, page) =>
        filters['explore_tab'] == 'accommodation'
        ? Future.error(Exception('Offline'))
        : fallback.fetchListings(filters: filters, page: page);
    final catalog = catalogFor(repository);
    await catalog.start();
    expect(catalog.exploreTotals, hasLength(2));
    expect(catalog.error, isNull);
    await catalog.selectExploreTab(ExploreTab.accommodation);
    expect(catalog.error, isNotNull);
    expect(repository.calls, hasLength(4));
    repository.loader = null;
    await catalog.selectExploreTab(ExploreTab.experience);
    await catalog.selectExploreTab(ExploreTab.accommodation);
    expect(catalog.items.single.module, 'accommodations');
    expect(catalog.exploreTotals, hasLength(3));
    expect(repository.calls, hasLength(5));
    final pending = Completer<TouristCatalogPage>();
    repository.loader = (_, _) => pending.future;
    final refresh = catalog.refresh();
    catalog.dispose();
    pending.complete((
      items: catalogFixtures,
      total: 999,
      page: 1,
      lastPage: 1,
    ));
    await refresh;
    expect(catalog.exploreTotals, isEmpty);
  });

  test('a forced refresh ignores late responses from the same area', () async {
    final repository = FakeTouristCatalogRepository();
    final catalog = catalogFor(repository);
    addTearDown(catalog.dispose);
    await catalog.start();
    final pending = Completer<TouristCatalogPage>();
    repository.loader = (_, _) => pending.future;
    final older = catalog.refresh();
    repository.loader = null;
    await catalog.refresh();
    pending.complete((
      items: catalogFixtures,
      total: 999,
      page: 1,
      lastPage: 1,
    ));
    await older;
    expect(catalog.total, 2);
    expect(catalog.exploreTotals, {
      ExploreTab.experience: 2,
      ExploreTab.accommodation: 1,
      ExploreTab.events: 1,
    });
    expect(catalog.isLoading, isFalse);
    expect(catalog.error, isNull);
  });

  testWidgets(
    'Home tabs switch results and keep nearby sections and details navigation',
    (tester) async {
      await pumpCatalog(tester, FakeTouristCatalogRepository());
      await selectTab(tester, ExploreTab.experience);
      final catalog = tester
          .element(find.byType(Scaffold).first)
          .read<TouristCatalogProvider>();
      expect(catalog.total, 2);
      expect(catalogTabLabel('Experiences'), findsOneWidget);
      expect(catalogTabLabel('Accommodation'), findsOneWidget);
      expect(catalogTabLabel('Events'), findsOneWidget);
      expect(find.byTooltip('Browse villages'), findsNothing);
      expect(find.byTooltip('Sort listings'), findsNothing);
      expect(find.byTooltip('Clear filters'), findsNothing);
      await selectTab(tester, ExploreTab.accommodation);
      expect(catalog.items.single.module, 'accommodations');
      expect(find.text('Nearby attractions'), findsOneWidget);
      expect(find.text('Local offerings'), findsOneWidget);
      final card = find.byKey(const ValueKey('accommodations:1'));
      await tester.scrollUntilVisible(
        card,
        180,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(card);
      await tester.pumpAndSettle();
      await tester.tap(find.text('View full details'));
      await tester.pumpAndSettle();
      expect(find.byType(TouristListingDetailsScreen), findsOneWidget);
      await tester.tap(find.byTooltip('Back'));
      await tester.pumpAndSettle();
      expect(catalog.exploreTab, ExploreTab.accommodation);
      await selectTab(tester, ExploreTab.events);
      expect(catalog.items.single.module, 'events');
      expect(catalogTabLabel('Events'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('tabs remain usable with empty and failed results', (
    tester,
  ) async {
    final repository = FakeTouristCatalogRepository();
    repository.listings.removeWhere(
      (listing) => listing.module == 'accommodations',
    );
    final fallback = FakeTouristCatalogRepository(
      listings: repository.listings,
    );
    repository.loader = (filters, page) => filters['explore_tab'] == 'events'
        ? Future.error(Exception('Offline'))
        : fallback.fetchListings(filters: filters, page: page);
    await pumpCatalog(tester, repository);
    await selectTab(tester, ExploreTab.accommodation);
    expect(catalogTabLabel('Accommodation'), findsOneWidget);
    repository.loader = (_, _) async => throw Exception('Offline');
    await selectTab(tester, ExploreTab.events);
    expect(find.byKey(const Key('explore-tabs')), findsOneWidget);
    repository.loader = null;
    await selectTab(tester, ExploreTab.experience);
    expect(catalogTabLabel('Experiences'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  for (final size in [
    const Size(320, 640),
    const Size(390, 850),
    const Size(640, 360),
    const Size(1024, 850),
  ]) {
    testWidgets('tabs have distinct colors and support large text at $size', (
      tester,
    ) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      var selected = ExploreTab.experience;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Padding(
              padding: const EdgeInsets.all(14),
              child: StatefulBuilder(
                builder: (context, setState) => ExploreListingTabs(
                  selected: selected,
                  totals: {for (final tab in ExploreTab.values) tab: 125},
                  onSelected: (value) => setState(() => selected = value),
                ),
              ),
            ),
          ),
        ),
      );
      expect(
        find.descendant(
          of: find.byType(ExploreListingTabs),
          matching: find.byType(Scrollable),
        ),
        findsNothing,
      );
      final colors = <Color>{};
      for (final tab in ExploreTab.values) {
        final bounds = tester.getRect(
          find.byKey(Key('explore-tab-${tab.name}')),
        );
        expect(bounds.left, greaterThanOrEqualTo(14));
        expect(bounds.right, lessThanOrEqualTo(size.width - 14));
        expect(bounds.width, greaterThanOrEqualTo(48));
        await selectTab(tester, tab);
        expect(selected, tab);
        final material = tester.widget<Material>(
          find.byKey(Key('explore-tab-surface-${tab.name}')),
        );
        expect(material.color, Colors.transparent);
        final label = tester.widget<Text>(
          find.descendant(
            of: find.byKey(Key('explore-tab-${tab.name}')),
            matching: find.byType(Text),
          ),
        );
        colors.add(label.style!.color!);
        expect(label.data, isNot(contains('(')));
        expect(label.semanticsLabel, contains('125 listings'));
        expect(label.maxLines, isNull);
        expect(label.style!.fontWeight, FontWeight.w700);
      }
      expect(colors, hasLength(3));
      expect(tester.takeException(), isNull);
    });
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:setu/providers/tourist_catalog_provider.dart';
import 'package:setu/models/tourist_listing.dart';
import 'package:setu/screens/search/search_screen.dart';

import 'helpers/catalog_test_helpers.dart';
import 'helpers/fake_tourist_catalog_repository.dart';

const community = 'Weavers, makers & performers';
const listings = [
  TouristListing(
    id: 1,
    module: 'tours',
    name: 'First craft trail',
    communities: [community, 'Other community'],
    details: {'Communities': '$community, Other community'},
  ),
  TouristListing(
    id: 2,
    module: 'tours',
    name: 'Second craft trail',
    communities: [community],
    details: {'Communities': community},
  ),
  TouristListing(id: 3, module: 'tours', name: community),
  TouristListing(id: 4, module: 'events', name: community),
];

void main() {
  testWidgets(
    'community chip opens exact tours and its filter can be cleared',
    (tester) async {
      final repository = FakeTouristCatalogRepository(listings: listings);
      await pumpCatalog(tester, repository);
      GoRouter.of(tester.element(find.byType(Scaffold).first))
          .go('/discover/tours/1');
      await tester.pumpAndSettle();
      final tag = find.byTooltip('Browse community: $community');
      await tester.scrollUntilVisible(
        tag,
        120,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      await tester.tap(tag);
      await tester.pumpAndSettle();
      expect(find.byType(SearchScreen), findsOneWidget);
      expect(find.byKey(const Key('catalog-community')), findsOneWidget);
      final catalog = tester
          .element(find.byType(SearchScreen))
          .read<TouristCatalogProvider>();
      expect(repository.calls.last['community'], community);
      expect(repository.calls.last['module'], 'tours');
      expect(catalog.query, isEmpty);
      expect(catalog.items.map((item) => item.id), [1, 2]);
      await tester.tap(find.byTooltip('Clear community'));
      await tester.pumpAndSettle();
      expect(catalog.community, isNull);
      expect(repository.calls.last.containsKey('community'), isFalse);
      expect(find.byKey(const Key('catalog-community')), findsNothing);
      expect(catalog.items.map((item) => item.id), [1, 2, 3]);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'community survives search pagination and sort, and clears on new browsing choices',
    (tester) async {
      final repository = FakeTouristCatalogRepository(listings: listings)
        ..pageSize = 1;
      await pumpCatalog(tester, repository);
      final catalog = tester
          .element(find.byType(Scaffold).first)
          .read<TouristCatalogProvider>();
      await catalog.browseCommunity(community);
      await catalog.loadMore();
      expect(catalog.items.map((item) => item.id), [1, 2]);
      expect(repository.calls.last['community'], community);
      expect(repository.calls.last['page'], 2);
      await catalog.setQuery('Second');
      await catalog.setSort('name');
      expect(catalog.items.single.id, 2);
      expect(repository.calls.last['community'], community);
      await catalog.setModule('events');
      expect(catalog.community, isNull);
      await catalog.browseCommunity(community);
      await catalog.browseCategory('tours', 'Cultural');
      expect(catalog.community, isNull);
      await catalog.browseCommunity(community);
      await catalog.reset();
      await tester.pumpAndSettle();
      expect(catalog.community, isNull);
      expect(repository.calls.last.containsKey('community'), isFalse);
    },
  );

  for (final size in [const Size(320, 568), const Size(640, 360)]) {
    testWidgets('community chips navigate on $size with large text', (
      tester,
    ) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final repository = FakeTouristCatalogRepository(listings: listings);
      await pumpCatalog(tester, repository);
      GoRouter.of(tester.element(find.byType(Scaffold).first))
          .go('/discover/tours/1');
      await tester.pumpAndSettle();
      final tag = find.byTooltip('Browse community: $community');
      await tester.scrollUntilVisible(
        tag,
        120,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      await tester.tap(tag);
      await tester.pumpAndSettle();
      expect(find.byType(SearchScreen), findsOneWidget);
      expect(repository.calls.last['community'], community);
      expect(tester.takeException(), isNull);
    });
  }
}

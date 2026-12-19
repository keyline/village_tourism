import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:setu/models/tourist_listing.dart';
import 'package:setu/providers/tourist_catalog_provider.dart';
import 'package:setu/screens/search/search_screen.dart';
import 'package:setu/widgets/tourist_listing_card.dart';
import 'package:setu/widgets/listing_category_tags.dart';
import 'package:setu/widgets/tourist_listing_preview_sheet.dart';

import 'helpers/catalog_test_helpers.dart';
import 'helpers/fake_tourist_catalog_repository.dart';

const categories = {
  'tours': 'Cultural',
  'attractions': 'Natural Heritage',
  'events': 'Festival',
  'accommodations': 'Guest House',
  'offerings': 'Basketry',
  'local-businesses': 'Jewellery & Crafts',
};

List<TouristListing> fixtures(String module, String category) => [
  TouristListing(
    id: 1,
    module: module,
    name: 'Chosen listing',
    types: [category, 'Second category'],
    state: 'Odisha',
    district: 'Koraput',
  ),
  TouristListing(
    id: 2,
    module: module,
    name: 'Other listing',
    description: category,
    types: const ['Different'],
  ),
];

Future<void> reveal(WidgetTester tester, Finder finder) async {
  await tester.scrollUntilVisible(
    finder,
    180,
    scrollable: find.byType(Scrollable).first,
  );
  await tester.pumpAndSettle();
}

void expectCategoryResults(
  WidgetTester tester,
  FakeTouristCatalogRepository repository,
  String module,
  String category,
) {
  expect(find.byType(SearchScreen), findsOneWidget);
  expect(find.byType(TouristListingPreviewSheet), findsNothing);
  expect(find.byKey(const Key('catalog-category')), findsOneWidget);
  expect(repository.calls.last['module'], module);
  expect(repository.calls.last['category'], category);
  final catalog = tester
      .element(find.byType(SearchScreen))
      .read<TouristCatalogProvider>();
  expect(catalog.items.map((item) => item.name), ['Chosen listing']);
  expect(catalog.query, isEmpty);
}

void main() {
  for (final entry in categories.entries) {
    final module = entry.key;
    final category = entry.value;
    final tooltip = 'Browse ${touristListingModules[module]}: $category';

    testWidgets(
      '$module detail tags open exact category results and can clear',
      (tester) async {
        final repository = FakeTouristCatalogRepository(
          listings: fixtures(module, category),
        );
        await pumpCatalog(tester, repository);
        if ([
          'attractions',
          'events',
          'accommodations',
          'offerings',
        ].contains(module)) {
          await chooseCatalogModule(tester, touristListingModules[module]!);
        }
        final router = GoRouter.of(tester.element(find.byType(Scaffold).first));
        router.go('/discover/$module/1');
        await tester.pumpAndSettle();
        await tester.ensureVisible(find.byTooltip(tooltip));
        await tester.pumpAndSettle();
        await tester.tap(find.byTooltip(tooltip));
        await tester.pumpAndSettle();
        expectCategoryResults(tester, repository, module, category);
        await tester.ensureVisible(find.byTooltip('Clear category'));
        await tester.pumpAndSettle();
        await tester.tap(find.byTooltip('Clear category'));
        await tester.pumpAndSettle();
        expect(repository.calls.last.containsKey('category'), isFalse);
        expect(find.byKey(const Key('catalog-category')), findsNothing);
        expect(
          tester
              .element(find.byType(SearchScreen))
              .read<TouristCatalogProvider>()
              .items,
          hasLength(2),
        );
      },
    );

    testWidgets(
      '$module card categories are plain text and keep normal card navigation',
      (tester) async {
        final repository = FakeTouristCatalogRepository(
          listings: fixtures(module, category),
        );
        await pumpCatalog(tester, repository);
        if ([
          'attractions',
          'events',
          'accommodations',
          'offerings',
        ].contains(module)) {
          await chooseCatalogModule(tester, touristListingModules[module]!);
        }
        final categoryText = find.text('$category \u00b7 Second category');
        await reveal(tester, categoryText);
        expect(find.byTooltip(tooltip), findsNothing);
        expect(
          find.descendant(
            of: find.byType(TouristListingCard),
            matching: find.byType(ActionChip),
          ),
          findsNothing,
        );
        await tester.tap(categoryText);
        await tester.pumpAndSettle();
        expect(find.byType(TouristListingPreviewSheet), findsOneWidget);
        expect(find.byType(SearchScreen), findsNothing);
      },
    );

    testWidgets(
      '$module Quick View category closes the sheet and opens results',
      (tester) async {
        final repository = FakeTouristCatalogRepository(
          listings: fixtures(module, category),
        );
        await pumpCatalog(tester, repository);
        if ([
          'attractions',
          'events',
          'accommodations',
          'offerings',
        ].contains(module)) {
          await chooseCatalogModule(tester, touristListingModules[module]!);
        }
        await reveal(tester, find.text('Chosen listing'));
        await tester.tap(
          find.ancestor(
            of: find.text('Chosen listing'),
            matching: find.byType(TouristListingCard),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.byType(TouristListingPreviewSheet), findsOneWidget);
        final tag = find.descendant(
          of: find.byType(TouristListingPreviewSheet),
          matching: find.byTooltip(tooltip),
        );
        await tester.ensureVisible(tag);
        await tester.pumpAndSettle();
        await tester.tap(tag);
        await tester.pumpAndSettle();
        expectCategoryResults(tester, repository, module, category);
      },
    );
  }

  testWidgets(
    'category persists through search and pagination and clears on module change',
    (tester) async {
      final repository = FakeTouristCatalogRepository(
        listings: [
          ...fixtures('events', 'Festival'),
          const TouristListing(
            id: 3,
            module: 'events',
            name: 'Another festival',
            types: ['Festival'],
          ),
        ],
      )..pageSize = 1;
      await pumpCatalog(tester, repository);
      final router = GoRouter.of(tester.element(find.byType(Scaffold).first));
      router.go('/search?module=events&category=Festival');
      await tester.pumpAndSettle();
      final catalog = tester
          .element(find.byType(SearchScreen))
          .read<TouristCatalogProvider>();
      await catalog.loadMore();
      await tester.pumpAndSettle();
      expect(repository.calls.last['category'], 'Festival');
      expect(catalog.items, hasLength(2));
      router.go('/search?module=events&category=Festival&q=Another');
      await tester.pumpAndSettle();
      expect(catalog.query, 'Another');
      expect(catalog.category, 'Festival');
      expect(catalog.items.single.name, 'Another festival');
      await catalog.setModule('tours');
      await tester.pumpAndSettle();
      expect(catalog.category, isNull);
      expect(repository.calls.last.containsKey('category'), isFalse);
      await catalog.browseCategory('events', 'Festival');
      await catalog.reset();
      await tester.pumpAndSettle();
      expect(catalog.category, isNull);
    },
  );

  testWidgets(
    'pending text search cannot overwrite a category opened on another page',
    (tester) async {
      final repository = FakeTouristCatalogRepository(
        listings: fixtures('events', 'Festival'),
      );
      await pumpCatalog(tester, repository);
      await tester.enterText(find.byType(TextField).first, 'Old search');
      openListingCategory(
        tester.element(find.byType(Scaffold).first),
        fixtures('events', 'Festival').first,
        'Festival',
      );
      await tester.pumpAndSettle();
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pumpAndSettle();
      expectCategoryResults(tester, repository, 'events', 'Festival');
    },
  );

  for (final size in [const Size(320, 568), const Size(640, 360)]) {
    testWidgets('category tags work on $size with large text', (tester) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final repository = FakeTouristCatalogRepository(
        listings: fixtures('events', 'Festival'),
      );
      await pumpCatalog(tester, repository);
      GoRouter.of(tester.element(find.byType(Scaffold).first))
          .go('/discover/events/1');
      await tester.pumpAndSettle();
      final tag = find.byTooltip('Browse Events: Second category');
      await tester.scrollUntilVisible(
        tag,
        120,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      await tester.tap(tag);
      await tester.pumpAndSettle();
      expect(find.byType(SearchScreen), findsOneWidget);
      expect(repository.calls.last['category'], 'Second category');
      expect(tester.takeException(), isNull);
    });
  }
}

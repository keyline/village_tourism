import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:setu/screens/listing_details/tourist_listing_details_screen.dart';
import 'package:setu/screens/search/search_screen.dart';
import 'package:setu/screens/villages/villages_screen.dart';

import 'helpers/catalog_test_helpers.dart';
import 'helpers/fake_tourist_catalog_repository.dart';

Future<void> showSection(WidgetTester tester, Finder target) async {
  await tester.scrollUntilVisible(
    target,
    160,
    scrollable: find.byType(Scrollable).first,
  );
  await tester.ensureVisible(target);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('village banner opens the database village directory', (
    tester,
  ) async {
    await pumpCatalog(tester, FakeTouristCatalogRepository());
    final banner = find.byKey(const ValueKey('explore-banner-0'));
    await showSection(tester, banner);
    await tester.tap(banner);
    await tester.pumpAndSettle();
    expect(find.byType(VillagesScreen), findsOneWidget);
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('explore-banners')), findsOneWidget);
  });

  testWidgets('next banner opens actual offerings and preserves the area', (
    tester,
  ) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    final repository = FakeTouristCatalogRepository();
    await pumpCatalog(tester, repository);
    await chooseCatalogLocation(tester, 'state', 'odisha');
    await chooseCatalogLocation(tester, 'district', '42');
    await showSection(tester, find.byKey(const Key('explore-banners')));
    await tester.tap(find.byTooltip('Next banner'));
    await tester.pumpAndSettle();
    final craftBanner = find.byKey(const ValueKey('explore-banner-1'));
    expect(find.text('Local makers.\nLasting memories.'), findsOneWidget);
    await tester.tap(craftBanner);
    await tester.pumpAndSettle();
    expect(find.byType(SearchScreen), findsOneWidget);
    expect(find.text('1 listing'), findsOneWidget);
    expect(repository.calls.last['module'], 'offerings');
    expect(repository.calls.last['district_id'], '42');
    expect(find.byKey(const Key('explore-banners')), findsNothing);
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    await chooseCatalogModule(tester, 'All');
    await showSection(tester, find.byKey(const Key('explore-banners')));
    expect(find.text('Discover villages').hitTestable(), findsOneWidget);
    await tester.tap(find.byTooltip('Next banner'));
    await tester.pumpAndSettle();
    expect(find.text('Explore local offerings').hitTestable(), findsOneWidget);
    await tester.tap(find.byTooltip('Next banner'));
    await tester.pumpAndSettle();
    expect(find.text('Discover villages').hitTestable(), findsOneWidget);
  });

  testWidgets('nearby section asks for an area and opens its real attraction', (
    tester,
  ) async {
    await pumpCatalog(tester, FakeTouristCatalogRepository());
    expect(find.byKey(const ValueKey('nearby-attractions:1')), findsNothing);
    await showSection(tester, find.text('Choose area'));
    await tester.tap(find.text('Choose area'));
    await tester.pumpAndSettle();
    await chooseCatalogLocation(tester, 'state', 'odisha');
    await chooseCatalogLocation(tester, 'district', '42');
    await tester.tap(find.byKey(const Key('catalog-show-listings')));
    await tester.pumpAndSettle();
    expect(find.text('In Koraput'), findsOneWidget);
    final attraction = find.byKey(const ValueKey('nearby-attractions:1'));
    await showSection(tester, attraction);
    await tester.tap(attraction);
    await tester.pumpAndSettle();
    expect(find.byType(TouristListingDetailsScreen), findsOneWidget);
    expect(find.text('A village heritage landscape.'), findsOneWidget);
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    await showSection(tester, find.text('View all'));
    await tester.tap(find.text('View all'));
    await tester.pumpAndSettle();
    expect(find.byType(SearchScreen), findsOneWidget);
    expect(find.text('1 listing'), findsOneWidget);
    expect(find.byKey(const Key('nearby-attractions')), findsNothing);
  });

  testWidgets(
    'empty and unavailable nearby data keep the main catalogue usable',
    (tester) async {
      final repository = FakeTouristCatalogRepository();
      await pumpCatalog(tester, repository);
      await chooseCatalogLocation(tester, 'state', 'odisha');
      await chooseCatalogLocation(tester, 'district', '42');
      await chooseCatalogLocation(tester, 'village', '42');
      expect(
        find.text('No attractions listed in Jeypore yet.'),
        findsOneWidget,
      );
      expect(find.text('2 listings'), findsOneWidget);
      repository.loader = (filters, _) async {
        if (filters['module'] == 'attractions') throw Exception('Offline');
        return (items: catalogFixtures, page: 1, lastPage: 1, total: 6);
      };
      await chooseCatalogLocation(tester, 'village', '');
      expect(find.text('Retry attractions'), findsOneWidget);
      expect(find.text('6 listings'), findsOneWidget);
      repository.loader = null;
      await showSection(tester, find.text('Retry attractions'));
      await tester.tap(find.text('Retry attractions'));
      await tester.pumpAndSettle();
      expect(find.text('Retry attractions'), findsNothing);
      expect(
        find.byKey(const ValueKey('nearby-attractions:1')),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    },
  );

  for (final width in [320.0, 390.0, 1024.0]) {
    testWidgets(
      'banners and nearby attractions fit ${width}px with larger text',
      (tester) async {
        tester.view.physicalSize = Size(width, 850);
        tester.view.devicePixelRatio = 1;
        tester.platformDispatcher.textScaleFactorTestValue = 2;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        await pumpCatalog(tester, FakeTouristCatalogRepository());
        await chooseCatalogLocation(tester, 'state', 'odisha');
        await showSection(tester, find.byKey(const Key('explore-banners')));
        await tester.tap(find.byTooltip('Next banner'));
        await tester.pumpAndSettle();
        await showSection(
          tester,
          find.byKey(const ValueKey('nearby-attractions:1')),
        );
        expect(tester.takeException(), isNull);
      },
    );
  }
}

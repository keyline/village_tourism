import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:setu/models/tourist_listing.dart';
import 'package:setu/screens/explore/widgets/explore_brand_header.dart';
import 'package:setu/widgets/notifications_button.dart';
import 'package:setu/widgets/tourist_listing_card.dart';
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

Finder attractionText(String text) => find.descendant(
  of: find.byKey(const Key('nearby-attractions')),
  matching: find.text(text),
);

void main() {
  for (final size in [
    const Size(390, 844),
    const Size(320, 568),
    const Size(640, 360),
  ]) {
    testWidgets(
      'Home brand header stays fixed while content scrolls at $size',
      (tester) async {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1;
        tester.platformDispatcher.textScaleFactorTestValue = 1.5;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        await pumpCatalog(tester, FakeTouristCatalogRepository());
        final header = find.byType(ExploreBrandHeader);
        final before = tester.getRect(header);
        await tester.drag(
          find.byType(CustomScrollView).first,
          const Offset(0, -550),
        );
        await tester.pumpAndSettle();
        expect(
          tester
              .state<ScrollableState>(find.byType(Scrollable).first)
              .position
              .pixels,
          greaterThan(0),
        );
        expect(tester.getRect(header), before);
        expect(find.byType(NotificationsButton).hitTestable(), findsNothing);
        expect(tester.takeException(), isNull);
      },
    );
  }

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
    await showSection(tester, attractionText('Choose area'));
    await tester.tap(attractionText('Choose area'));
    await tester.pumpAndSettle();
    await chooseCatalogLocation(tester, 'state', 'odisha');
    await chooseCatalogLocation(tester, 'district', '42');
    await tester.tap(find.byKey(const Key('catalog-show-listings')));
    await tester.pumpAndSettle();
    expect(attractionText('In Koraput'), findsOneWidget);
    await revealCatalogTabs(tester);
    expect(catalogTabLabel('Experiences'), findsOneWidget);
    expect(find.byKey(const ValueKey('attractions:1')), findsNothing);
    tester
        .state<ScrollableState>(find.byType(Scrollable).first)
        .position
        .jumpTo(0);
    await tester.pumpAndSettle();
    final attraction = find.byKey(const ValueKey('nearby-attractions:1'));
    await showSection(tester, attraction);
    await tester.tap(attraction);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('View full details'));
    await tester.tap(find.text('View full details'));
    await tester.pumpAndSettle();
    expect(find.byType(TouristListingDetailsScreen), findsOneWidget);
    expect(find.text('A village heritage landscape.'), findsOneWidget);
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    await showSection(tester, attractionText('View All'));
    await tester.tap(attractionText('View All'));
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
      await showSection(
        tester,
        find.text('No attractions listed in Jeypore yet.'),
      );
      expect(
        find.text('No attractions listed in Jeypore yet.'),
        findsOneWidget,
      );
      await revealCatalogTabs(tester);
      expect(catalogTabLabel('Experiences'), findsOneWidget);
      repository.loader = (filters, _) async {
        if (filters['module'] == 'attractions') throw Exception('Offline');
        return (
          items: catalogFixtures
              .where(
                (item) => ['tours', 'local-businesses'].contains(item.module),
              )
              .toList(),
          page: 1,
          lastPage: 1,
          total: 2,
        );
      };
      await chooseCatalogLocation(tester, 'village', '');
      tester
          .state<ScrollableState>(find.byType(Scrollable).first)
          .position
          .jumpTo(0);
      await tester.pumpAndSettle();
      await showSection(tester, find.text('Retry attractions'));
      expect(find.text('Retry attractions'), findsOneWidget);
      await revealCatalogTabs(tester);
      expect(catalogTabLabel('Experiences'), findsOneWidget);
      repository.loader = null;
      tester
          .state<ScrollableState>(find.byType(Scrollable).first)
          .position
          .jumpTo(0);
      await tester.pumpAndSettle();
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
      'nearby attractions use a single horizontally scrolling row at ${width}px with larger text',
      (tester) async {
        tester.view.physicalSize = Size(width, 850);
        tester.view.devicePixelRatio = 1;
        tester.platformDispatcher.textScaleFactorTestValue = 2;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        SharedPreferences.setMockInitialValues({'larger_text': true});
        final preferences = await SharedPreferences.getInstance();
        await pumpCatalog(
          tester,
          FakeTouristCatalogRepository(
            listings: [
              ...catalogFixtures,
              const TouristListing(
                id: 2,
                module: 'attractions',
                name: 'Community heritage and village craft landscape',
                state: 'Odisha',
                district: 'Koraput',
                villages: ['Dasmantpur'],
                types: ['Natural heritage', 'Cultural heritage'],
                photos: [
                  TouristListingPhoto(
                    url: 'assets/images/village.jpg',
                    thumbnailUrl: 'assets/images/village.jpg',
                  ),
                ],
              ),
              const TouristListing(
                id: 3,
                module: 'attractions',
                name: 'Forest trail',
                state: 'Odisha',
                district: 'Koraput',
              ),
            ],
          ),
          preferences: preferences,
        );
        await chooseCatalogLocation(tester, 'state', 'odisha');
        await showSection(tester, find.byKey(const Key('explore-banners')));
        await tester.tap(find.byTooltip('Next banner'));
        await tester.pumpAndSettle();
        await showSection(
          tester,
          find.byKey(const ValueKey('nearby-attractions:1')),
        );
        final first = find.byKey(const ValueKey('nearby-attractions:1'));
        final second = find.byKey(const ValueKey('nearby-attractions:2'));
        final third = find.byKey(const ValueKey('nearby-attractions:3'));
        expect(tester.widget(first), isA<TouristListingCard>());
        final firstRect = tester.getRect(first);
        final secondRect = tester.getRect(second);
        expect(firstRect.top, closeTo(secondRect.top, 1));
        expect(firstRect.height, closeTo(secondRect.height, 1));
        expect(secondRect.left, greaterThan(firstRect.right));
        expect(firstRect.width, inInclusiveRange(180, 260));
        expect(firstRect.height, lessThan(400));
        expect(third, findsOneWidget);
        expect(tester.getRect(third).top, closeTo(firstRect.top, 1));
        expect(tester.getRect(third).height, closeTo(firstRect.height, 1));
        final carousel = find.byKey(const Key('nearby-attractions-scroll'));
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
      },
    );
  }
}

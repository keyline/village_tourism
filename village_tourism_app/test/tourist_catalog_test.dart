import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:setu/app.dart';
import 'package:setu/data/tourist_catalog_repository.dart';
import 'package:setu/models/tourist_listing.dart';
import 'package:setu/models/app_update_policy.dart';
import 'package:setu/providers/app_update_provider.dart';
import 'package:setu/providers/tourist_catalog_provider.dart';
import 'package:setu/screens/listing_details/tourist_listing_details_screen.dart';
import 'package:setu/widgets/tourist_listing_card.dart';

import 'helpers/catalog_test_helpers.dart' as helpers;
import 'helpers/content_test_helpers.dart';
import 'helpers/fake_location_repository.dart';
import 'helpers/fake_tourist_catalog_repository.dart';
import 'helpers/fake_tourist_repository.dart';
import 'helpers/fake_villager_content_repository.dart';

Future<void> pumpCatalog(
  WidgetTester tester,
  FakeTouristCatalogRepository repository,
) async {
  await tester.pumpWidget(
    TourismApp(
      catalogRepository: repository,
      locationRepository: FakeLocationRepository(
        states: [contentState],
        villages: contentVillages,
      ),
      touristRepository: FakeTouristRepository(),
      contentRepository: FakeVillagerContentRepository(),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> chooseLocation(
  WidgetTester tester,
  String kind,
  String value,
) async {
  await helpers.chooseCatalogLocation(tester, kind, value);
}

void main() {
  testWidgets(
    'public details show uploaded photos and open video previews on YouTube',
    (tester) async {
      const listing = TouristListing(
        id: 7,
        module: 'tours',
        name: 'Photo trail',
        state: 'Odisha',
        photos: [
          TouristListingPhoto(
            url: 'assets/images/village.jpg',
            thumbnailUrl: 'assets/images/village.jpg',
            description: 'Village weaving',
          ),
          TouristListingPhoto(
            url: 'assets/images/village.jpg',
            thumbnailUrl: 'assets/images/village.jpg',
          ),
        ],
        videos: ['https://youtu.be/dQw4w9WgXcQ'],
      );
      final calls = <MethodCall>[];
      const channel = MethodChannel('plugins.flutter.io/url_launcher');
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(channel, (
        call,
      ) async {
        calls.add(call);
        return true;
      });
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          channel,
          null,
        ),
      );
      await pumpCatalog(
        tester,
        FakeTouristCatalogRepository(listings: [listing]),
      );
      GoRouter.of(tester.element(find.byType(Scaffold).first))
          .go('/discover/tours/7');
      await tester.pumpAndSettle();
      expect(
        find.descendant(
          of: find.byType(AppBar),
          matching: find.text('Photo trail'),
        ),
        findsOneWidget,
      );
      expect(find.text('1 / 2'), findsOneWidget);
      await tester.drag(find.byType(PageView), const Offset(-600, 0));
      await tester.pumpAndSettle();
      expect(find.text('2 / 2'), findsOneWidget);
      await tester.drag(find.byType(ListView), const Offset(0, -500));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.byKey(const ValueKey('preview-video-0')),
        160,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(find.byKey(const ValueKey('preview-video-0')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('preview-video-0')));
      await tester.pumpAndSettle();
      expect(
        calls.single.arguments['url'],
        'https://www.youtube.com/watch?v=dQw4w9WgXcQ',
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'six modules use real data without invented prices, distances or hosts',
    (tester) async {
      await pumpCatalog(tester, FakeTouristCatalogRepository());
      await helpers.revealCatalogTabs(tester);
      expect(helpers.catalogTabLabel('Experiences'), findsOneWidget);
      tester
          .state<ScrollableState>(find.byType(Scrollable).first)
          .position
          .jumpTo(0);
      await tester.pumpAndSettle();
      for (final label in touristListingModules.values) {
        expect(find.widgetWithText(ChoiceChip, label), findsOneWidget);
      }
      expect(find.text('Free'), findsNothing);
      expect(find.textContaining('km away'), findsNothing);
      expect(find.textContaining('Hosted by'), findsNothing);
      await helpers.chooseCatalogModule(tester, 'Local businesses');
      await tester.pumpAndSettle();
      expect(find.text('1 listing'), findsOneWidget);
      expect(
        tester
            .widget<TouristListingCard>(find.byType(TouristListingCard))
            .listing
            .name,
        'Sabai craft',
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'search waits for typing then combines state district village and module',
    (tester) async {
      final repository = FakeTouristCatalogRepository();
      await pumpCatalog(tester, repository);
      await chooseLocation(tester, 'state', 'odisha');
      await chooseLocation(tester, 'district', '42');
      await chooseLocation(tester, 'village', '41');
      await helpers.chooseCatalogModule(tester, 'Tours');
      await tester.pumpAndSettle();
      tester
          .state<ScrollableState>(find.byType(Scrollable).first)
          .position
          .jumpTo(0);
      await tester.pumpAndSettle();
      final before = repository.calls.length;
      await tester.enterText(find.byType(TextField), 'craft');
      await tester.pump(const Duration(milliseconds: 200));
      expect(repository.calls.length, before);
      await tester.pump(const Duration(milliseconds: 200));
      await tester.pumpAndSettle();
      expect(find.text('1 listing'), findsOneWidget);
      expect(repository.calls.last['village_id'], '41');
      expect(repository.calls.last['q'], 'craft');
      await tester.tap(find.byTooltip('Filters'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Clear all'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('catalog-show-listings')));
      await tester.pumpAndSettle();
      await helpers.revealCatalogTabs(tester);
      expect(helpers.catalogTabLabel('Experiences'), findsOneWidget);
      tester
          .state<ScrollableState>(find.byType(Scrollable).first)
          .position
          .jumpTo(0);
      await tester.pumpAndSettle();
      expect(
        tester.widget<TextField>(find.byType(TextField)).controller!.text,
        isEmpty,
      );
    },
  );

  testWidgets('empty and network states retry without sample listings', (
    tester,
  ) async {
    final repository = FakeTouristCatalogRepository();
    repository.loader = (_, _) async => throw Exception('Offline');
    await pumpCatalog(tester, repository);
    expect(find.byType(TouristListingCard), findsNothing);
    await tester.scrollUntilVisible(
      find.text('Retry'),
      160,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Retry'));
    await tester.pumpAndSettle();
    expect(find.text('Retry').hitTestable(), findsOneWidget);
    repository.loader = null;
    repository.listings = [];
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('No listings found'),
      160,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    expect(find.text('No listings found'), findsOneWidget);
    expect(find.byType(TouristListingCard), findsNothing);
    final catalog = tester
        .element(find.byType(Scaffold).first)
        .read<TouristCatalogProvider>();
    await catalog.setModule('events');
    await tester.pumpAndSettle();
    expect(find.text('No events found'), findsOneWidget);
    await catalog.setModule('accommodations');
    await tester.pumpAndSettle();
    expect(find.text('No accommodations found'), findsOneWidget);
    await catalog.setModule(null);
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('No listings found'),
      160,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('No listings found'), findsOneWidget);
  });

  testWidgets(
    'load more preserves records and refresh removes withdrawn listings',
    (tester) async {
      final repository = FakeTouristCatalogRepository()..pageSize = 1;
      await pumpCatalog(tester, repository);
      await tester.scrollUntilVisible(
        find.byKey(const ValueKey('tours:1')),
        160,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      expect(find.byType(TouristListingCard), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Load more'),
        160,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(find.text('Load more'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Load more'));
      await tester.pumpAndSettle();
      expect(repository.calls.last['page'], 2);
      final context = tester.element(find.byType(Scaffold).first);
      expect(context.read<TouristCatalogProvider>().items, hasLength(2));
      repository.listings = [];
      await context.read<TouristCatalogProvider>().refresh();
      await tester.pumpAndSettle();
      expect(find.text('No listings found'), findsOneWidget);
    },
  );

  testWidgets('card opens server details and Back keeps the search', (
    tester,
  ) async {
    await pumpCatalog(tester, FakeTouristCatalogRepository());
    await tester.enterText(find.byType(TextField), 'craft trail');
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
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
    expect(find.byType(TouristListingDetailsScreen), findsOneWidget);
    expect(
      find.text('Explore weaving traditions and natural dyes.'),
      findsOneWidget,
    );
    expect(find.byType(NavigationBar), findsNothing);
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    expect(
      tester.widget<TextField>(find.byType(TextField)).controller!.text,
      'craft trail',
    );
    expect(find.text('1 listing'), findsOneWidget);
  });

  for (final listing in catalogFixtures) {
    testWidgets(
      'direct public detail displays ${listing.module} without login',
      (tester) async {
        await pumpCatalog(tester, FakeTouristCatalogRepository());
        final context = tester.element(find.byType(Scaffold).first);
        GoRouter.of(context).go('/discover/${listing.module}/${listing.id}');
        await tester.pumpAndSettle();
        expect(find.byType(TouristListingDetailsScreen), findsOneWidget);
        expect(find.text(listing.name), findsNWidgets(2));
        expect(
          find.descendant(
            of: find.byType(AppBar),
            matching: find.text(listing.name),
          ),
          findsOneWidget,
        );
        for (final detail in listing.details.entries) {
          await tester.ensureVisible(find.text(detail.value));
          expect(find.text(detail.key), findsOneWidget);
        }
        expect(find.text('Free'), findsNothing);
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets('a withdrawn detail replaces its previous content on refresh', (
    tester,
  ) async {
    final repository = FakeTouristCatalogRepository();
    await pumpCatalog(tester, repository);
    GoRouter.of(tester.element(find.byType(Scaffold).first))
        .go('/discover/tours/1');
    await tester.pumpAndSettle();
    repository.listings = [];
    expect(find.byTooltip('Refresh listing'), findsNothing);
    await tester.drag(find.byType(ListView).last, const Offset(0, 400));
    await tester.pumpAndSettle();
    expect(find.text('This listing is no longer available.'), findsOneWidget);
    expect(find.text('Kotpad Craft Trail'), findsNothing);
  });

  testWidgets('pending network request shows a loading state', (tester) async {
    final updates = AppUpdateProvider(
      platform: MobilePlatform.android,
      loadVersion: () async => '0.1.0',
      loadPolicy: (_) async => const AppUpdatePolicy(),
    );
    await updates.check();
    final pending = Completer<TouristCatalogPage>();
    final repository = FakeTouristCatalogRepository()
      ..loader = (_, _) => pending.future;
    await tester.pumpWidget(
      TourismApp(
        appUpdate: updates,
        catalogRepository: repository,
        locationRepository: FakeLocationRepository(),
        touristRepository: FakeTouristRepository(),
        contentRepository: FakeVillagerContentRepository(),
      ),
    );
    await tester.pump();
    expect(find.byType(LinearProgressIndicator), findsWidgets);
    expect(find.byType(TouristListingCard), findsNothing);
    pending.complete((
      items: catalogFixtures
          .where((item) => ['tours', 'local-businesses'].contains(item.module))
          .toList(),
      page: 1,
      lastPage: 1,
      total: 2,
    ));
    await tester.pumpAndSettle();
    await helpers.revealCatalogTabs(tester);
    expect(helpers.catalogTabLabel('Experiences'), findsOneWidget);
    tester
        .state<ScrollableState>(find.byType(Scrollable).first)
        .position
        .jumpTo(0);
    await tester.pumpAndSettle();
  });
}

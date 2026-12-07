import 'helpers/fake_villager_content_repository.dart';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:setu/app.dart';
import 'package:setu/data/demo_listings.dart';
import 'package:setu/models/listing.dart';
import 'package:setu/screens/attraction_details/attraction_details_screen.dart';
import 'package:setu/screens/listing_details/listing_details_screen.dart';
import 'package:setu/screens/listing_details/widgets/listing_photo_gallery.dart';
import 'package:setu/widgets/listing_preview_sheet.dart';
import 'package:setu/widgets/listing_price.dart';

void main() {
  test('listing lookup uses stable IDs and rejects unavailable listings', () {
    for (final listing in demoListings) {
      expect(listingById(listing.id), same(listing));
      expect(listing.photos.first, listing.image);
      expect(listing.photos.length, greaterThan(1));
      expect(listing.hostDescription, isNotEmpty);
    }
    expect(listingById('missing'), isNull);
    expect(listingById(null), isNull);
  });

  for (final listing in demoListings) {
    testWidgets('direct link shows complete details for ${listing.id}', (
      tester,
    ) async {
      tester.platformDispatcher.defaultRouteNameTestValue =
          '/listings/${listing.id}';
      addTearDown(tester.platformDispatcher.clearDefaultRouteNameTestValue);
      await tester.pumpWidget(
        TourismApp(contentRepository: FakeVillagerContentRepository()),
      );
      await tester.pumpAndSettle();

      expect(find.byType(ListingDetailsScreen), findsOneWidget);
      expect(find.byType(NavigationBar), findsNothing);
      expect(find.text(listing.title), findsOneWidget);
      expect(find.text(listing.description), findsOneWidget);
      expect(
        find.text('${listing.village.name}, ${listing.state.label}'),
        findsOneWidget,
      );
      expect(
        find.text('${listing.distanceKm.toStringAsFixed(1)} km away'),
        findsOneWidget,
      );
      expect(find.text(listingPrice(listing)), findsOneWidget);
      expect(find.text(listing.host), findsOneWidget);
      expect(find.text(listing.hostDescription), findsOneWidget);
      final isEvent = listing.type == ListingType.event;
      expect(
        find.text('Event schedule'),
        isEvent ? findsOneWidget : findsNothing,
      );
      if (isEvent) {
        expect(
          find.text(DateFormat('EEEE, d MMM yyyy').format(listing.eventDate!)),
          findsOneWidget,
        );
        expect(find.text(listing.eventVenue), findsOneWidget);
        expect(
          find.text(
            '${DateFormat('h:mm a').format(listing.eventDate!)} – ${DateFormat('h:mm a').format(listing.eventEndDate!)}',
          ),
          findsOneWidget,
        );
      }
      await tester.tap(find.byTooltip('Back'));
      await tester.pumpAndSettle();
      expect(find.byType(TextField), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets(
    'photo swipes and thumbnails keep the gallery selection in sync',
    (tester) async {
      tester.platformDispatcher.defaultRouteNameTestValue =
          '/listings/homestay';
      addTearDown(tester.platformDispatcher.clearDefaultRouteNameTestValue);
      await tester.pumpWidget(
        TourismApp(contentRepository: FakeVillagerContentRepository()),
      );
      await tester.pumpAndSettle();
      final gallery = find.byType(ListingPhotoGallery);
      expect(find.text('1 / 3'), findsOneWidget);
      await tester.drag(
        find.descendant(of: gallery, matching: find.byType(PageView)),
        const Offset(-700, 0),
      );
      await tester.pumpAndSettle();
      expect(find.text('2 / 3'), findsOneWidget);
      await tester.ensureVisible(find.byTooltip('Show photo 3'));
      await tester.tap(find.byTooltip('Show photo 3'));
      await tester.pumpAndSettle();
      expect(find.text('3 / 3'), findsOneWidget);
      await tester.tap(find.byTooltip('Show photo 1'));
      await tester.pumpAndSettle();
      expect(find.text('1 / 3'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'preview opens full details and Back restores Explore filters and scroll',
    (tester) async {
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
      final explorePosition = tester
          .state<ScrollableState>(find.byType(Scrollable).first)
          .position;
      final savedOffset = explorePosition.pixels;
      await tester.scrollUntilVisible(
        find.text('View full details'),
        100,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('View full details'));
      await tester.pumpAndSettle();
      expect(find.byType(ListingPreviewSheet), findsNothing);
      final screen = find.byType(ListingDetailsScreen);
      expect(screen, findsOneWidget);
      expect(
        GoRouterState.of(tester.element(screen)).uri.path,
        '/listings/pipili-applique',
      );
      await tester.tap(find.byTooltip('Back'));
      await tester.pumpAndSettle();
      expect(explorePosition.pixels, closeTo(savedOffset, 0.1));
      await tester.scrollUntilVisible(
        find.byType(TextField),
        -150,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      expect(
        tester.widget<TextField>(find.byType(TextField)).controller!.text,
        'applique',
      );
      expect(find.byType(ListingPreviewSheet), findsNothing);
    },
  );

  testWidgets('full listing details return to their originating attraction', (
    tester,
  ) async {
    tester.platformDispatcher.defaultRouteNameTestValue =
        '/attractions/dalma-wildlife-sanctuary';
    addTearDown(tester.platformDispatcher.clearDefaultRouteNameTestValue);
    await tester.pumpWidget(
      TourismApp(contentRepository: FakeVillagerContentRepository()),
    );
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('A slower stay in Amadubi'),
      150,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('A slower stay in Amadubi'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('View full details'),
      100,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('View full details'));
    await tester.pumpAndSettle();
    expect(find.byType(ListingDetailsScreen), findsOneWidget);
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    expect(find.byType(AttractionDetailsScreen), findsOneWidget);
    expect(find.text('Dalma Wildlife Sanctuary'), findsOneWidget);
    expect(find.byType(ListingPreviewSheet), findsNothing);
  });

  testWidgets('unknown listing link recovers to Explore', (tester) async {
    tester.platformDispatcher.defaultRouteNameTestValue = '/listings/missing';
    addTearDown(tester.platformDispatcher.clearDefaultRouteNameTestValue);
    await tester.pumpWidget(
      TourismApp(contentRepository: FakeVillagerContentRepository()),
    );
    await tester.pumpAndSettle();
    expect(find.text('Page not found'), findsOneWidget);
    await tester.tap(find.text('Explore villages'));
    await tester.pumpAndSettle();
    expect(find.byType(TextField), findsOneWidget);
  });

  for (final size in [
    const Size(320, 700),
    const Size(390, 844),
    const Size(640, 360),
    const Size(1024, 768),
  ]) {
    testWidgets('listing details fit $size with enlarged text', (tester) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      tester.platformDispatcher.defaultRouteNameTestValue =
          '/listings/paitkar-workshop';
      addTearDown(tester.platformDispatcher.clearDefaultRouteNameTestValue);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      for (final scale in [1.0, 2.0]) {
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        await tester.pumpWidget(
          TourismApp(
            contentRepository: FakeVillagerContentRepository(),
            key: ValueKey(scale),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        await tester.scrollUntilVisible(
          find.text('Meet your host'),
          150,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.text(demoListings.last.hostDescription), findsOneWidget);
      }
    });
  }
}

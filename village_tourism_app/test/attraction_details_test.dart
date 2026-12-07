import 'helpers/fake_villager_content_repository.dart';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:setu/app.dart';
import 'package:setu/data/demo_attractions.dart';
import 'package:setu/data/demo_listings.dart';
import 'package:setu/widgets/listing_preview_sheet.dart';
import 'package:setu/screens/attraction_details/attraction_details_screen.dart';

void main() {
  testWidgets(
    'card opens details and Back restores search and scroll position',
    (tester) async {
      await tester.pumpWidget(
        TourismApp(contentRepository: FakeVillagerContentRepository()),
      );
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'applique');
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Konark Sun Temple'));
      await tester.pumpAndSettle();
      final position = tester
          .state<ScrollableState>(find.byType(Scrollable).first)
          .position
          .pixels;
      final router =
          tester.widget<MaterialApp>(find.byType(MaterialApp)).routerConfig!
              as GoRouter;

      await tester.tap(find.text('Konark Sun Temple'));
      await tester.pumpAndSettle();
      expect(find.byType(AttractionDetailsScreen), findsOneWidget);
      expect(
        GoRouterState.of(tester.element(find.byType(AttractionDetailsScreen)))
            .uri
            .path,
        '/attractions/konark-sun-temple',
      );
      expect(find.byType(NavigationBar), findsNothing);

      await tester.tap(find.byTooltip('Back'));
      await tester.pumpAndSettle();
      expect(router.routeInformationProvider.value.uri.path, '/explore');
      expect(
        tester.widget<TextField>(find.byType(TextField)).controller!.text,
        'applique',
      );
      expect(
        tester
            .state<ScrollableState>(find.byType(Scrollable).first)
            .position
            .pixels,
        closeTo(position, 0.1),
      );
      expect(tester.takeException(), isNull);
    },
  );

  for (final attraction in demoAttractions) {
    testWidgets('direct link opens ${attraction.name} with local experiences', (
      tester,
    ) async {
      tester.platformDispatcher.defaultRouteNameTestValue =
          '/attractions/${attraction.id}';
      addTearDown(tester.platformDispatcher.clearDefaultRouteNameTestValue);
      await tester.pumpWidget(
        TourismApp(contentRepository: FakeVillagerContentRepository()),
      );
      await tester.pumpAndSettle();

      expect(find.text(attraction.name), findsOneWidget);
      expect(find.text(attraction.description), findsOneWidget);
      expect(
        find.text('${attraction.place}, ${attraction.state.label}'),
        findsOneWidget,
      );
      for (final village in attraction.villages) {
        expect(find.widgetWithText(Chip, village.name), findsOneWidget);
      }
      for (final listing in demoListings) {
        final isRelated =
            listing.state.id == attraction.state.id &&
            attraction.villages.any(
              (village) => village.id == listing.village.id,
            );
        expect(
          find.widgetWithText(ListTile, listing.title),
          isRelated ? findsOneWidget : findsNothing,
        );
      }

      await tester.tap(find.byTooltip('Back'));
      await tester.pumpAndSettle();
      expect(find.byType(TextField), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('unknown attraction recovers to Explore', (tester) async {
    tester.platformDispatcher.defaultRouteNameTestValue =
        '/attractions/missing';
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

  testWidgets('local experience opens its preview from attraction details', (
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
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('A slower stay in Amadubi'));
    await tester.pumpAndSettle();
    expect(find.byType(ListingPreviewSheet), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Hosted by Amadubi Village Hosts'),
      100,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.pumpAndSettle();
    expect(find.text('Hosted by Amadubi Village Hosts'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.byTooltip('Close preview'),
      -100,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Close preview'));
    await tester.pumpAndSettle();
    expect(find.byType(AttractionDetailsScreen), findsOneWidget);
  });

  for (final size in [
    const Size(320, 700),
    const Size(390, 844),
    const Size(1024, 768),
  ]) {
    testWidgets(
      'attraction details fit ${size.width.toInt()}px and large text',
      (tester) async {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        tester.platformDispatcher.defaultRouteNameTestValue =
            '/attractions/dalma-wildlife-sanctuary';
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
            find.text('Paint a Paitkar story in Amadubi'),
            200,
            scrollable: find.byType(Scrollable).first,
          );
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
        }
      },
    );
  }
}

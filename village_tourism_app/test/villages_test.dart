import 'helpers/fake_villager_content_repository.dart';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:setu/app.dart';
import 'package:setu/screens/search/search_screen.dart';
import 'package:setu/screens/villages/villages_screen.dart';
import 'package:setu/screens/villages/widgets/village_card.dart';
import 'package:setu/widgets/location_bar.dart';

void main() {
  testWidgets(
    'Discover villages opens a scoped browser and selected village results',
    (tester) async {
      await tester.pumpWidget(
        TourismApp(contentRepository: FakeVillagerContentRepository()),
      );
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Discover villages'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Discover villages'));
      await tester.pumpAndSettle();
      expect(find.byType(VillagesScreen), findsOneWidget);
      expect(find.widgetWithText(VillageCard, 'Pipili'), findsOneWidget);
      expect(find.widgetWithText(VillageCard, 'Amadubi'), findsNothing);
      await tester.enterText(find.byType(TextField), '  PIPILI  ');
      await tester.pumpAndSettle();
      expect(find.text('1 village in Odisha'), findsOneWidget);
      await tester.tap(find.widgetWithText(VillageCard, 'Pipili'));
      await tester.pumpAndSettle();
      expect(find.byType(SearchScreen), findsOneWidget);
      expect(find.byType(VillagesScreen), findsNothing);
      expect(
        tester.widget<LocationBar>(find.byType(LocationBar)).village?.name,
        'Pipili',
      );
      expect(find.text('1 experience to explore'), findsOneWidget);
    },
  );

  testWidgets('village search has an empty state and can change state', (
    tester,
  ) async {
    tester.platformDispatcher.defaultRouteNameTestValue = '/villages';
    addTearDown(tester.platformDispatcher.clearDefaultRouteNameTestValue);
    await tester.pumpWidget(
      TourismApp(contentRepository: FakeVillagerContentRepository()),
    );
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'not-a-village');
    await tester.pumpAndSettle();
    expect(find.text('No villages found'), findsOneWidget);
    await tester.tap(find.text('Clear search'));
    await tester.pumpAndSettle();
    expect(find.byType(VillageCard), findsNWidgets(2));
    await tester.tap(find.widgetWithText(TextButton, 'Odisha ▾'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('location-option-jharkhand')));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(VillageCard, 'Pipili'), findsNothing);
    expect(find.widgetWithText(VillageCard, 'Maluti'), findsOneWidget);
    await tester.tap(find.widgetWithText(VillageCard, 'Maluti'));
    await tester.pumpAndSettle();
    expect(find.byType(SearchScreen), findsOneWidget);
    final location = tester.widget<LocationBar>(find.byType(LocationBar));
    expect(location.state.label, 'Jharkhand');
    expect(location.village?.name, 'Maluti');
    expect(find.text('1 experience to explore'), findsOneWidget);
  });

  testWidgets(
    'browsing from search clears stale query while selecting a village',
    (tester) async {
      tester.platformDispatcher.defaultRouteNameTestValue =
          '/search?q=applique';
      addTearDown(tester.platformDispatcher.clearDefaultRouteNameTestValue);
      await tester.pumpWidget(
        TourismApp(contentRepository: FakeVillagerContentRepository()),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Browse villages'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(TextButton, 'Odisha ▾'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('location-option-jharkhand')));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(VillageCard, 'Amadubi'));
      await tester.pumpAndSettle();
      expect(find.byType(VillagesScreen), findsNothing);
      expect(
        tester.widget<TextField>(find.byType(TextField)).controller!.text,
        isEmpty,
      );
      expect(find.text('2 experiences to explore'), findsOneWidget);
      final location = tester.widget<LocationBar>(find.byType(LocationBar));
      expect(location.state.label, 'Jharkhand');
      expect(location.village?.name, 'Amadubi');
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'village browser is usable on a small screen with enlarged text',
    (tester) async {
      tester.view.physicalSize = const Size(320, 700);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      tester.platformDispatcher.defaultRouteNameTestValue = '/villages';
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      addTearDown(tester.platformDispatcher.clearDefaultRouteNameTestValue);
      await tester.pumpWidget(
        TourismApp(contentRepository: FakeVillagerContentRepository()),
      );
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.widgetWithText(VillageCard, 'Pipili'),
        150,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(VillageCard, 'Pipili'));
      await tester.pumpAndSettle();
      expect(find.byType(SearchScreen), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}

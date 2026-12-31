import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:setu/models/village.dart';
import 'package:setu/navigator/app_routes.dart';
import 'package:setu/providers/tourist_catalog_provider.dart';
import 'package:setu/screens/search/search_screen.dart';
import 'package:setu/screens/villages/villages_screen.dart';

import 'helpers/catalog_test_helpers.dart';
import 'helpers/content_test_helpers.dart' show contentState, contentVillages;
import 'helpers/fake_location_repository.dart';
import 'helpers/fake_tourist_catalog_repository.dart';

Future<void> browseVillages(WidgetTester tester) async {
  GoRouter.of(tester.element(find.byType(Scaffold).first))
      .pushNamed(AppRoutes.villages);
  await tester.pumpAndSettle();
}

void main() {
  Village villageWithAvailability(bool hasListings) => Village.fromJson({
    'id': 99,
    'name': 'Empty village',
    'state': 'Odisha',
    'district': 'Koraput',
    'state_id': 21,
    'district_id': 42,
    'has_listings': hasListings,
  }, state: contentState);

  testWidgets(
    'villages without public listings are excluded from names, counts, and search',
    (tester) async {
      await pumpCatalog(
        tester,
        FakeTouristCatalogRepository(),
        locationRepository: FakeLocationRepository(
          states: [contentState],
          villages: [...contentVillages, villageWithAvailability(false)],
        ),
      );
      await chooseCatalogLocation(tester, 'state', 'odisha');
      await browseVillages(tester);
      expect(find.text('2 villages in Odisha'), findsOneWidget);
      expect(find.text('Empty village'), findsNothing);
      final catalog = tester
          .element(find.byType(VillagesScreen))
          .read<TouristCatalogProvider>();
      expect(catalog.directory.villages, hasLength(3));
      await tester.enterText(find.byType(TextField), 'Empty village');
      await tester.pumpAndSettle();
      expect(find.text('No villages found'), findsOneWidget);
      await tester.tap(find.text('Clear search'));
      await tester.pumpAndSettle();
      expect(find.text('2 villages in Odisha'), findsOneWidget);
    },
  );

  testWidgets(
    'refresh removes a village when its last public listing is deactivated',
    (tester) async {
      final locations = FakeLocationRepository(
        states: [contentState],
        villages: [villageWithAvailability(true)],
      );
      await pumpCatalog(
        tester,
        FakeTouristCatalogRepository(),
        locationRepository: locations,
      );
      await chooseCatalogLocation(tester, 'state', 'odisha');
      await browseVillages(tester);
      expect(find.text('1 village in Odisha'), findsOneWidget);
      locations.villages = [villageWithAvailability(false)];
      await tester
          .element(find.byType(VillagesScreen))
          .read<TouristCatalogProvider>()
          .directory
          .refresh();
      await tester.pumpAndSettle();
      expect(find.text('Empty village'), findsNothing);
      expect(find.text('No villages found'), findsOneWidget);
    },
  );

  testWidgets(
    'all districts shows searchable villages across the selected state',
    (tester) async {
      final repository = FakeTouristCatalogRepository();
      await pumpCatalog(tester, repository);
      await chooseCatalogLocation(tester, 'state', 'odisha');
      await browseVillages(tester);
      expect(find.text('2 villages in Odisha'), findsOneWidget);
      expect(find.widgetWithText(ActionChip, 'All districts'), findsOneWidget);
      await chooseCatalogLocation(tester, 'district', '42');
      expect(find.text('2 villages in Koraput'), findsOneWidget);
      await chooseCatalogLocation(tester, 'district', '');
      expect(find.text('2 villages in Odisha'), findsOneWidget);
      await tester.enterText(find.byType(TextField), ' DASMAN ');
      await tester.pumpAndSettle();
      expect(find.text('1 village in Odisha'), findsOneWidget);
      await tester.tap(find.widgetWithText(ListTile, 'Dasmantpur'));
      await tester.pumpAndSettle();
      expect(find.byType(SearchScreen), findsOneWidget);
      expect(repository.calls.last['village_id'], '41');
      expect(find.text('3 listings'), findsOneWidget);
    },
  );

  testWidgets(
    'village browser uses active database locations and scopes public results',
    (tester) async {
      await pumpCatalog(tester, FakeTouristCatalogRepository());
      await chooseCatalogLocation(tester, 'state', 'odisha');
      await chooseCatalogLocation(tester, 'district', '42');
      await browseVillages(tester);
      expect(find.byType(VillagesScreen), findsOneWidget);
      await tester.enterText(find.byType(TextField), '  DASMAN  ');
      await tester.pumpAndSettle();
      expect(find.text('1 village in Koraput'), findsOneWidget);
      await tester.tap(find.widgetWithText(ListTile, 'Dasmantpur'));
      await tester.pumpAndSettle();
      expect(find.byType(SearchScreen), findsOneWidget);
      expect(find.text('3 listings'), findsOneWidget);
    },
  );

  testWidgets(
    'village search can clear an empty result and change administrative area',
    (tester) async {
      await pumpCatalog(tester, FakeTouristCatalogRepository());
      await chooseCatalogLocation(tester, 'state', 'odisha');
      await chooseCatalogLocation(tester, 'district', '42');
      await browseVillages(tester);
      await tester.enterText(find.byType(TextField), 'missing');
      await tester.pumpAndSettle();
      expect(find.text('No villages found'), findsOneWidget);
      await tester.tap(find.text('Clear search'));
      await tester.pumpAndSettle();
      expect(find.text('2 villages in Koraput'), findsOneWidget);
      await chooseCatalogLocation(tester, 'state', 'jharkhand');
      expect(find.text('Amadubi'), findsOneWidget);
    },
  );

  testWidgets(
    'choosing a village from search clears a stale query and module',
    (tester) async {
      await pumpCatalog(tester, FakeTouristCatalogRepository());
      await chooseCatalogLocation(tester, 'state', 'odisha');
      await chooseCatalogLocation(tester, 'district', '42');
      final context = tester.element(find.byType(Scaffold).first);
      GoRouter.of(context).go('/search?q=missing&module=tours');
      await tester.pumpAndSettle();
      await browseVillages(tester);
      await tester.tap(find.widgetWithText(ListTile, 'Jeypore'));
      await tester.pumpAndSettle();
      expect(find.byType(SearchScreen), findsOneWidget);
      expect(
        tester.widget<TextField>(find.byType(TextField)).controller!.text,
        isEmpty,
      );
      expect(find.text('2 listings'), findsOneWidget);
      expect(
        tester
            .widget<ChoiceChip>(find.widgetWithText(ChoiceChip, 'All'))
            .selected,
        isTrue,
      );
    },
  );

  testWidgets(
    'village browser fits compact width with keyboard and enlarged text',
    (tester) async {
      tester.view.physicalSize = const Size(320, 700);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await pumpCatalog(tester, FakeTouristCatalogRepository());
      await chooseCatalogLocation(tester, 'state', 'odisha');
      await chooseCatalogLocation(tester, 'district', '42');
      await browseVillages(tester);
      await tester.showKeyboard(find.byType(TextField));
      await tester.pumpAndSettle();
      expect(find.text('Dasmantpur'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:setu/providers/tourist_catalog_provider.dart';

import 'helpers/catalog_test_helpers.dart';
import 'helpers/fake_tourist_catalog_repository.dart';

void main() {
  testWidgets(
    'database location selectors reset child filters and restore after restart',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      final preferences = await SharedPreferences.getInstance();
      await pumpCatalog(
        tester,
        FakeTouristCatalogRepository(),
        preferences: preferences,
      );
      await chooseCatalogLocation(tester, 'state', 'odisha');
      await chooseCatalogLocation(tester, 'district', '42');
      await chooseCatalogLocation(tester, 'village', '41');
      expect(find.text('Experiences (2)'), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpAndSettle();
      final repository = FakeTouristCatalogRepository();
      await pumpCatalog(tester, repository, preferences: preferences);
      expect(find.text('Dasmantpur, Koraput, Odisha'), findsWidgets);
      expect(
        repository.calls
            .where((call) => call['explore_tab'] == 'experience')
            .single['village_id'],
        '41',
      );
      expect(find.text('Experiences (2)'), findsOneWidget);
    },
  );

  testWidgets(
    'corrupt or deleted saved locations recover to all public listings',
    (tester) async {
      for (final saved in [
        '{invalid',
        '{"state":"removed","district":"42","village":"41"}',
      ]) {
        SharedPreferences.setMockInitialValues({
          TouristCatalogProvider.locationPreferenceKey: saved,
        });
        final preferences = await SharedPreferences.getInstance();
        await tester.pumpWidget(const SizedBox.shrink());
        await pumpCatalog(
          tester,
          FakeTouristCatalogRepository(),
          preferences: preferences,
        );
        expect(find.text('All states'), findsNothing);
        expect(find.byTooltip('Filters'), findsOneWidget);
        expect(find.text('Experiences (3)'), findsOneWidget);
        expect(tester.takeException(), isNull);
      }
    },
  );

  testWidgets(
    'closing a location picker retains the query and current selection',
    (tester) async {
      await pumpCatalog(tester, FakeTouristCatalogRepository());
      await searchCatalog(tester, 'craft');
      await tester.tap(find.byTooltip('Filters'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('catalog-state')));
      await tester.pumpAndSettle();
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.widgetWithText(ListTile, 'All states'), findsOneWidget);
      await tester.tap(find.byKey(const Key('catalog-show-listings')));
      await tester.pumpAndSettle();
      expect(
        tester.widget<TextField>(find.byType(TextField)).controller!.text,
        'craft',
      );
      expect(find.text('All states'), findsNothing);
    },
  );

  testWidgets(
    'location search remains usable at compact width with the keyboard',
    (tester) async {
      tester.view.physicalSize = const Size(320, 700);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await pumpCatalog(tester, FakeTouristCatalogRepository());
      await tester.tap(find.byTooltip('Filters'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('catalog-state')));
      await tester.pumpAndSettle();
      final field = find.byKey(const Key('location-search'));
      await tester.enterText(field, 'ODISHA');
      await tester.showKeyboard(field);
      await tester.pumpAndSettle();
      expect(find.widgetWithText(ListTile, 'Odisha'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}

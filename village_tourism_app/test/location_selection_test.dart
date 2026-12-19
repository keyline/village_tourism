import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:provider/provider.dart';
import 'package:setu/providers/tourist_catalog_provider.dart';
import 'package:setu/screens/explore/widgets/explore_brand_header.dart';
import 'package:setu/theme/heritage_theme.dart';

import 'helpers/catalog_test_helpers.dart';
import 'helpers/fake_tourist_catalog_repository.dart';

void main() {
  testWidgets('Clear all keeps the state and theme across restart', (
    tester,
  ) async {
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
    final catalog = tester
        .element(find.byType(ExploreBrandHeader))
        .read<TouristCatalogProvider>();
    await catalog.setSort('name');
    await catalog.setQuery('craft');
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Filters'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Clear all'));
    await tester.pumpAndSettle();
    expect(catalog.directory.state?.id, 'odisha');
    expect(catalog.directory.district, isNull);
    expect(catalog.directory.village, isNull);
    expect(catalog.filters, {
      'explore_tab': 'experience',
      'state_id': 21,
      'sort': 'newest',
    });
    expect(
      HeritageIdentity.of(tester.element(find.byType(ExploreBrandHeader))),
      HeritageRegion.odisha,
    );
    await tester.tap(find.byKey(const Key('catalog-show-listings')));
    await tester.pumpAndSettle();
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
    final repository = FakeTouristCatalogRepository();
    await pumpCatalog(tester, repository, preferences: preferences);
    expect(repository.calls.last['state_id'], 21);
    expect(repository.calls.last, isNot(contains('district_id')));
    expect(repository.calls.last, isNot(contains('village_id')));
    expect(
      HeritageIdentity.of(tester.element(find.byType(ExploreBrandHeader))),
      HeritageRegion.odisha,
    );
    expect(tester.takeException(), isNull);
  });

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
      await tester.scrollUntilVisible(
        find.byKey(const Key('explore-tabs')),
        160,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.byKey(const Key('explore-tabs')), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpAndSettle();
      final repository = FakeTouristCatalogRepository();
      await pumpCatalog(tester, repository, preferences: preferences);
      await tester.tap(find.byTooltip('Filters'));
      await tester.pumpAndSettle();
      expect(find.widgetWithText(ListTile, 'Dasmantpur'), findsOneWidget);
      await tester.tap(find.byKey(const Key('catalog-show-listings')));
      await tester.pumpAndSettle();
      expect(
        repository.calls
            .where((call) => call['explore_tab'] == 'experience')
            .single['village_id'],
        '41',
      );
      await tester.scrollUntilVisible(
        find.byKey(const Key('explore-tabs')),
        160,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.byKey(const Key('explore-tabs')), findsOneWidget);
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
        await revealCatalogTabs(tester);
        expect(catalogTabLabel('Experiences'), findsOneWidget);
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
      expect(find.text('All states'), findsNothing);
      expect(find.widgetWithText(ListTile, 'Odisha'), findsOneWidget);
      expect(find.byKey(const ValueKey('location-option-')), findsNothing);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.widgetWithText(ListTile, 'Choose state'), findsOneWidget);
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

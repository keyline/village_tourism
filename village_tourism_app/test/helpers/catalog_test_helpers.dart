import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:setu/app.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'content_test_helpers.dart';
import 'fake_location_repository.dart';
import 'fake_tourist_catalog_repository.dart';
import 'fake_tourist_repository.dart';
import 'fake_villager_content_repository.dart';

Future<void> pumpCatalog(
  WidgetTester tester,
  FakeTouristCatalogRepository repository, {
  SharedPreferences? preferences,
}) async {
  await tester.pumpWidget(
    TourismApp(
      catalogRepository: repository,
      locationRepository: FakeLocationRepository(
        states: [contentState],
        villages: contentVillages,
      ),
      touristRepository: FakeTouristRepository(),
      contentRepository: FakeVillagerContentRepository(),
      preferences: preferences,
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> chooseCatalogLocation(
  WidgetTester tester,
  String kind,
  String value,
) async {
  final button = find.byKey(Key('catalog-$kind'));
  final openedFilters = button.evaluate().isEmpty;
  if (openedFilters) {
    await tester.ensureVisible(find.byTooltip('Filters'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Filters'));
    await tester.pumpAndSettle();
  }
  await tester.scrollUntilVisible(
    button,
    -200,
    scrollable: find.byType(Scrollable).last,
  );
  await tester.pumpAndSettle();
  await tester.tap(button);
  await tester.pumpAndSettle();
  final choice = find.byKey(ValueKey('location-option-$value'));
  await tester.scrollUntilVisible(
    choice,
    160,
    scrollable: find.byType(Scrollable).last,
  );
  await tester.tap(choice);
  await tester.pumpAndSettle();
  if (openedFilters) {
    await tester.tap(find.byKey(const Key('catalog-show-listings')));
    await tester.pumpAndSettle();
  }
}

Future<void> chooseCatalogModule(WidgetTester tester, String label) async {
  final chip = find.widgetWithText(ChoiceChip, label);
  await tester.ensureVisible(chip);
  await tester.pumpAndSettle();
  await tester.tap(chip);
  await tester.pumpAndSettle();
}

Future<void> searchCatalog(WidgetTester tester, String query) async {
  await tester.enterText(find.byType(TextField).first, query);
  await tester.pump(const Duration(milliseconds: 400));
  await tester.pumpAndSettle();
}

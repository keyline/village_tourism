import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:setu/app.dart';
import 'package:setu/data/demo_locations.dart';
import 'package:setu/data/location_repository.dart';
import 'package:setu/providers/tourist_catalog_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'content_test_helpers.dart';
import 'fake_location_repository.dart';
import 'fake_tourist_catalog_repository.dart';
import 'fake_tourist_repository.dart';
import 'fake_villager_content_repository.dart';

Finder catalogTabLabel(String label) => find.descendant(
  of: find.byKey(const Key('explore-tabs')),
  matching: find.text(label),
);

Future<void> revealCatalogTabs(WidgetTester tester) async {
  await tester.scrollUntilVisible(
    find.byKey(const Key('explore-tabs')),
    200,
    scrollable: find
        .byWidgetPredicate(
          (widget) =>
              widget is Scrollable &&
              axisDirectionToAxis(widget.axisDirection) == Axis.vertical,
        )
        .first,
  );
  await tester.pumpAndSettle();
}

Future<void> pumpCatalog(
  WidgetTester tester,
  FakeTouristCatalogRepository repository, {
  SharedPreferences? preferences,
  LocationRepository? locationRepository,
}) async {
  await preferences?.setBool(
    TouristCatalogProvider.initialStateSelectionKey,
    true,
  );
  await tester.pumpWidget(
    TourismApp(
      catalogRepository: repository,
      locationRepository:
          locationRepository ??
          FakeLocationRepository(
            states: [
              contentState,
              tourismStates.singleWhere((state) => state.id == 'jharkhand'),
            ],
            villages: [
              ...contentVillages,
              ...tourismVillages.where(
                (village) => village.state.id == 'jharkhand',
              ),
            ],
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
    if (find.byTooltip('Filters').evaluate().isEmpty) {
      tester
          .state<ScrollableState>(find.byType(Scrollable).first)
          .position
          .jumpTo(0);
      await tester.pumpAndSettle();
    }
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

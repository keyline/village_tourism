import 'helpers/fake_villager_content_repository.dart';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:setu/app.dart';
import 'package:setu/data/demo_locations.dart';
import 'package:setu/providers/location_provider.dart';
import 'package:setu/widgets/location_bar.dart';
import 'package:setu/widgets/location_picker.dart';
import 'package:setu/screens/explore/widgets/nearby_attractions_section.dart';
import 'package:setu/screens/explore/widgets/village_hero.dart';

void main() {
  testWidgets(
    'two-tap selectors scope content, reset stale filters and restore on restart',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      final preferences = await SharedPreferences.getInstance();
      await tester.pumpWidget(
        TourismApp(
          contentRepository: FakeVillagerContentRepository(),
          preferences: preferences,
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('village-picker')));
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(ValueKey('location-option-${pipiliVillage.id}')),
      );
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'applique');
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('state-picker')));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('location-search')),
        '  JHARK  ',
      );
      await tester.pumpAndSettle();
      expect(find.widgetWithText(ListTile, 'Odisha'), findsNothing);
      await tester.tap(find.byKey(const ValueKey('location-option-jharkhand')));
      await tester.pumpAndSettle();
      expect(find.byType(LocationPicker), findsNothing);
      expect(
        tester.widget<TextField>(find.byType(TextField)).controller!.text,
        isEmpty,
      );
      final context = tester.element(find.byType(LocationBar));
      final location = context.read<LocationProvider>();
      expect(location.state.id, jharkhandState.id);
      expect(location.village, isNull);
      expect(
        tester.widget<VillageHero>(find.byType(VillageHero)).state.id,
        jharkhandState.id,
      );
      expect(
        tester
            .widget<NearbyAttractionsSection>(
              find.byType(NearbyAttractionsSection),
            )
            .state
            .id,
        jharkhandState.id,
      );
      expect(find.text('Konark Sun Temple'), findsNothing);

      await tester.tap(find.byKey(const Key('village-picker')));
      await tester.pumpAndSettle();
      expect(find.widgetWithText(ListTile, 'Pipili'), findsNothing);
      await tester.enterText(
        find.byKey(const Key('location-search')),
        'Pipili',
      );
      await tester.pumpAndSettle();
      expect(find.text('No matches. Try another name.'), findsOneWidget);
      await tester.tap(find.byTooltip('Clear location search'));
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(ValueKey('location-option-${malutiVillage.id}')),
      );
      await tester.pumpAndSettle();
      expect(find.byType(LocationPicker), findsNothing);
      expect(location.village?.id, malutiVillage.id);
      expect(find.text('Massanjore Dam'), findsOneWidget);
      expect(find.text('Dalma Wildlife Sanctuary'), findsNothing);

      await tester.pumpWidget(
        TourismApp(
          contentRepository: FakeVillagerContentRepository(),
          key: const ValueKey('restart'),
          preferences: preferences,
        ),
      );
      await tester.pumpAndSettle();
      final restored = tester.widget<LocationBar>(find.byType(LocationBar));
      expect(restored.state.id, jharkhandState.id);
      expect(restored.village?.id, malutiVillage.id);
      expect(find.text('Massanjore Dam'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'closing a picker leaves the current location and search intact',
    (tester) async {
      await tester.pumpWidget(
        TourismApp(contentRepository: FakeVillagerContentRepository()),
      );
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'applique');
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('state-picker')));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Close location picker'));
      await tester.pumpAndSettle();
      expect(
        tester.widget<LocationBar>(find.byType(LocationBar)).state.id,
        odishaState.id,
      );
      expect(
        tester.widget<TextField>(find.byType(TextField)).controller!.text,
        'applique',
      );
    },
  );

  testWidgets(
    'location search remains usable with enlarged text and keyboard',
    (tester) async {
      tester.view.physicalSize = const Size(320, 700);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetViewInsets);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await tester.pumpWidget(
        TourismApp(contentRepository: FakeVillagerContentRepository()),
      );
      await tester.pumpAndSettle();
      expect(
        tester.getSize(find.byKey(const Key('state-picker'))).height,
        greaterThanOrEqualTo(48),
      );
      expect(
        tester.getSize(find.byKey(const Key('village-picker'))).height,
        greaterThanOrEqualTo(48),
      );
      await tester.tap(find.byKey(const Key('state-picker')));
      await tester.pumpAndSettle();
      tester.view.viewInsets = const FakeViewPadding(bottom: 280);
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('location-search')),
        'Jharkhand',
      );
      await tester.pumpAndSettle();
      await tester.ensureVisible(
        find.byKey(const ValueKey('location-option-jharkhand')),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.tap(find.byKey(const ValueKey('location-option-jharkhand')));
      tester.view.resetViewInsets();
      await tester.pumpAndSettle();
      expect(
        tester.widget<LocationBar>(find.byType(LocationBar)).state.id,
        jharkhandState.id,
      );
      expect(tester.takeException(), isNull);
    },
  );
}

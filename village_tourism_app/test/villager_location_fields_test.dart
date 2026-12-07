import 'helpers/fake_villager_repository.dart';

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:setu/data/demo_locations.dart';
import 'package:setu/models/tourism_state.dart';
import 'package:setu/models/tourism_district.dart';
import 'package:setu/models/village.dart';
import 'package:setu/providers/location_provider.dart';
import 'package:setu/providers/village_directory_provider.dart';
import 'package:setu/screens/villager_registration/villager_registration_screen.dart';
import 'package:setu/theme/app_theme.dart';

import 'helpers/fake_location_repository.dart';
import 'helpers/tourist_action_helpers.dart';

const databaseVillage = Village(
  id: '41',
  name: 'Adhapara',
  district: 'Jharsuguda',
  state: odishaState,
  image: '',
  description: '',
);

Future<VillageDirectoryProvider> openRegistration(
  WidgetTester tester,
  FakeLocationRepository repository,
) async {
  final directory = VillageDirectoryProvider(repository);
  final session = testVillagerProvider(
    availableVillages: () => directory.availableVillages,
  );
  await session.requestCode('9876543210');
  await session.verifyCode('123456');
  addTearDown(repository.close);
  await tester.pumpWidget(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => directory),
        ChangeNotifierProvider(create: (_) => session),
        ChangeNotifierProvider(create: (_) => LocationProvider()),
      ],
      child: MaterialApp(
        theme: AppTheme.light,
        home: const VillagerRegistrationScreen(),
      ),
    ),
  );
  await tester.pump();
  return directory;
}

Future<void> chooseStateAndDistrict(WidgetTester tester) async {
  await tapVisible(tester, find.byKey(const Key('villager-state')));
  await tapVisible(tester, find.text('Odisha').last);
  await tapVisible(tester, find.byKey(const Key('villager-district')));
  await tapVisible(tester, find.text('Jharsuguda').last);
}

void main() {
  testWidgets(
    'loading locations disables submission until the directory is ready',
    (tester) async {
      final pending = Completer<List<TourismState>>();
      final repository = FakeLocationRepository(villages: [databaseVillage]);
      repository.statesLoader = () => pending.future;
      final directory = await openRegistration(tester, repository);
      expect(find.byType(LinearProgressIndicator), findsOneWidget);
      expect(
        tester
            .widget<FilledButton>(find.byKey(const Key('villager-continue')))
            .onPressed,
        isNull,
      );
      pending.complete([odishaState]);
      await tester.pumpAndSettle();
      expect(directory.state, isNull);
      await directory.selectState('odisha');
      directory.selectDistrict('Jharsuguda');
      await tester.pumpAndSettle();
      expect(directory.villages.single.id, '41');
      expect(find.byType(LinearProgressIndicator), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'failed loading retries and shows village names without districts',
    (tester) async {
      final repository = FakeLocationRepository(
        states: [odishaState],
        villages: [databaseVillage],
      );
      repository.statesLoader = () => Future.error(StateError('Offline'));
      final directory = await openRegistration(tester, repository);
      await tester.pumpAndSettle();
      expect(find.textContaining('Could not load locations'), findsOneWidget);
      expect(directory.villages, isEmpty);
      repository.statesLoader = null;
      await tapVisible(tester, find.text('Retry'));
      await chooseStateAndDistrict(tester);
      await tapVisible(tester, find.byKey(const Key('villager-village')));
      expect(find.text('Adhapara'), findsOneWidget);
      expect(find.text('Adhapara, Jharsuguda'), findsNothing);
      expect(directory.districts.values, contains('Jharsuguda'));
      expect(find.byKey(const Key('villager-village-search')), findsNothing);
      await tapVisible(tester, find.text('Adhapara'));

      expect(directory.selectedVillages.single.id, '41');
      expect(find.text('Pipili'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'district choices filter villages and changing district clears the selection',
    (tester) async {
      tester.view.physicalSize = const Size(320, 700);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      const otherVillage = Village(
        id: '42',
        name: 'Hadubangi',
        state: odishaState,
        district: 'Gajapati',
        stateId: 1,
        districtId: 3,
        image: '',
        description: '',
      );
      final directory = await openRegistration(
        tester,
        FakeLocationRepository(
          states: [odishaState],
          villages: [databaseVillage, otherVillage],
        ),
      );
      await tester.pumpAndSettle();
      await enterRequestField(tester, 'villager-first-name', 'Sita');
      await tapVisible(tester, find.byKey(const Key('villager-state')));
      await tapVisible(tester, find.text('Odisha').last);
      expect(directory.district, isNull);
      expect(directory.canSelectVillage, isFalse);
      await tapVisible(tester, find.byKey(const Key('villager-district')));
      await tapVisible(tester, find.text('Gajapati').last);
      expect(directory.villages, [otherVillage]);
      await tapVisible(tester, find.byKey(const Key('villager-village')));
      await tapVisible(tester, find.text('Hadubangi').last);
      expect(directory.selectedVillages, [otherVillage]);
      await tapVisible(tester, find.byKey(const Key('villager-district')));
      await tapVisible(tester, find.text('Jharsuguda').last);
      expect(directory.selectedVillages, isEmpty);
      expect(directory.villages, [databaseVillage]);
      expect(find.text('Sita'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'an empty directory explains optional location and allows submission',
    (tester) async {
      await openRegistration(
        tester,
        FakeLocationRepository(states: [], villages: []),
      );
      await tester.pumpAndSettle();
      expect(
        find.textContaining('You can leave your location blank'),
        findsOneWidget,
      );
      expect(
        tester
            .widget<FilledButton>(find.byKey(const Key('villager-continue')))
            .onPressed,
        isNotNull,
      );
      expect(find.text('Odisha'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'refresh clears a removed village without losing contact fields',
    (tester) async {
      final repository = FakeLocationRepository(
        states: [odishaState],
        villages: [databaseVillage],
      );
      final directory = await openRegistration(tester, repository);
      await tester.pumpAndSettle();
      await enterRequestField(tester, 'villager-first-name', 'Sita');
      await chooseStateAndDistrict(tester);
      await tapVisible(tester, find.byKey(const Key('villager-village')));
      await tapVisible(tester, find.text('Adhapara').last);
      repository.villages = [];
      repository.districtsLoader = (_) async => [
        const TourismDistrict(id: 'Jharsuguda', name: 'Jharsuguda'),
      ];
      await tapVisible(tester, find.byTooltip('Refresh locations'));
      expect(directory.selectedVillages, isEmpty);
      expect(find.text('Adhapara'), findsNothing);
      expect(find.text('Sita'), findsOneWidget);
      expect(
        find.textContaining('No active villages in this district'),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    },
  );
}

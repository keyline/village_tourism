import 'helpers/fake_villager_repository.dart';

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:setu/data/demo_locations.dart';
import 'package:setu/models/tourism_state.dart';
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
    availableVillages: () => directory.villages,
  );
  session.requestCode('9876543210');
  session.verifyCode('123456');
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
      await tapVisible(
        tester,
        find.byKey(const ValueKey('villager-village-odisha')),
      );
      expect(find.text('Adhapara'), findsOneWidget);
      expect(find.text('Jharsuguda'), findsNothing);
      final fieldRect = tester.getRect(
        find.byKey(const ValueKey('villager-village-odisha')),
      );
      final menuRect = tester.getRect(
        find
            .ancestor(
              of: find.text('Adhapara').last,
              matching: find.byType(Material),
            )
            .first,
      );
      expect(menuRect.left, closeTo(fieldRect.left, 1));
      expect(menuRect.width, closeTo(fieldRect.width, 1));
      await tapVisible(tester, find.text('Adhapara'));
      expect(directory.village!.id, '41');
      expect(find.text('Pipili'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'an empty directory has a clear message and prevents submission',
    (tester) async {
      await openRegistration(
        tester,
        FakeLocationRepository(states: [], villages: []),
      );
      await tester.pumpAndSettle();
      expect(
        find.textContaining('No villages are available for registration'),
        findsOneWidget,
      );
      expect(
        tester
            .widget<FilledButton>(find.byKey(const Key('villager-continue')))
            .onPressed,
        isNull,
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
      await enterRequestField(tester, 'villager-name', 'Sita');
      await tapVisible(
        tester,
        find.byKey(const ValueKey('villager-village-odisha')),
      );
      await tapVisible(tester, find.text('Adhapara'));
      repository.villages = [];
      await tapVisible(tester, find.byTooltip('Refresh locations'));
      expect(directory.village, isNull);
      expect(find.text('Adhapara'), findsNothing);
      expect(find.text('Sita'), findsOneWidget);
      expect(
        find.textContaining('No active villages in this state'),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    },
  );
}

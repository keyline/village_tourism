import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:setu/providers/connection_provider.dart';
import 'package:setu/screens/no_internet/no_internet_screen.dart';
import 'package:setu/theme/app_theme.dart';
import 'package:setu/widgets/connection_guard.dart';
import 'package:setu/app.dart';
import 'package:setu/screens/tourist_sign_in/tourist_sign_in_screen.dart';

import 'helpers/fake_location_repository.dart';
import 'helpers/fake_tourist_catalog_repository.dart';
import 'helpers/fake_tourist_repository.dart';
import 'helpers/fake_villager_content_repository.dart';

void main() {
  testWidgets('server recovery restores typed input without pressing Retry', (
    tester,
  ) async {
    var reachable = false;
    final connection = ConnectionProvider(
      checkNetwork: () async => true,
      networkChanges: const Stream.empty(),
      probe: () async {
        if (!reachable) throw StateError('Unavailable server');
      },
    );
    final controller = TextEditingController();
    addTearDown(connection.dispose);
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: connection,
        child: MaterialApp(
          theme: AppTheme.light,
          builder: (context, child) => ConnectionGuard(child: child!),
          home: Scaffold(body: TextField(controller: controller)),
        ),
      ),
    );
    await tester.enterText(find.byType(TextField), 'Unsent enquiry');
    connection.reportFailure();
    await tester.pumpAndSettle();
    expect(find.text('Unable to connect'), findsOneWidget);

    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    expect(find.byType(NoInternetScreen), findsOneWidget);
    reachable = true;
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    expect(find.byType(NoInternetScreen), findsNothing);
    expect(find.text('Unsent enquiry'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'automatic recovery pauses in the background and resumes on return',
    (tester) async {
      var reachable = false;
      var probes = 0;
      final connection = ConnectionProvider(
        checkNetwork: () async => true,
        networkChanges: const Stream.empty(),
        probe: () async {
          probes++;
          if (!reachable) throw StateError('Unavailable server');
        },
      );
      addTearDown(connection.dispose);
      await tester.pumpWidget(
        ChangeNotifierProvider.value(
          value: connection,
          child: MaterialApp(
            theme: AppTheme.light,
            builder: (context, child) => ConnectionGuard(child: child!),
            home: const Scaffold(body: Text('Original page')),
          ),
        ),
      );
      connection.reportFailure();
      await tester.pumpAndSettle();
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      await tester.pump(const Duration(seconds: 20));
      expect(probes, 0);

      reachable = true;
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();
      expect(probes, 1);
      expect(find.byType(NoInternetScreen), findsNothing);
      expect(find.text('Original page'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'app-wide recovery keeps the login route and typed email after system back',
    (tester) async {
      var available = true;
      final changes = StreamController<bool>.broadcast();
      addTearDown(changes.close);
      final connection = ConnectionProvider(
        checkNetwork: () async => available,
        networkChanges: changes.stream,
        probe: () async {},
      );
      await tester.pumpWidget(
        TourismApp(
          connection: connection,
          catalogRepository: FakeTouristCatalogRepository(),
          locationRepository: FakeLocationRepository(),
          touristRepository: FakeTouristRepository(),
          contentRepository: FakeVillagerContentRepository(),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Profile'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Sign in with email'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('tourist-email')),
        'unsent@example.test',
      );
      available = false;
      changes.add(false);
      await tester.pumpAndSettle();
      expect(find.text('No internet connection'), findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      available = true;
      changes.add(true);
      await tester.pumpAndSettle();
      expect(find.byType(TouristSignInScreen), findsOneWidget);
      expect(find.text('unsent@example.test'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'offline startup shows the shared page and recovers automatically',
    (tester) async {
      var available = false;
      final changes = StreamController<bool>.broadcast();
      addTearDown(changes.close);
      await tester.pumpWidget(
        TourismApp(
          connection: ConnectionProvider(
            checkNetwork: () async => available,
            networkChanges: changes.stream,
            probe: () async {},
          ),
          catalogRepository: FakeTouristCatalogRepository(),
          locationRepository: FakeLocationRepository(),
          touristRepository: FakeTouristRepository(),
          contentRepository: FakeVillagerContentRepository(),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('No internet connection'), findsOneWidget);
      available = true;
      changes.add(true);
      await tester.pumpAndSettle();
      expect(find.byType(NoInternetScreen), findsNothing);
      expect(find.text('Home'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'offline screen preserves an open form, its route, and input on recovery',
    (tester) async {
      final backHandling = <bool>[];
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'SystemNavigator.setFrameworkHandlesBack') {
            backHandling.add(call.arguments as bool);
          }
          return null;
        },
      );
      var available = true;
      final connection = ConnectionProvider(
        checkNetwork: () async => available,
        networkChanges: const Stream.empty(),
        probe: () async {},
      );
      final controller = TextEditingController();
      addTearDown(connection.dispose);
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        ChangeNotifierProvider.value(
          value: connection,
          child: MaterialApp(
            theme: AppTheme.light,
            builder: (context, child) => ConnectionGuard(child: child!),
            home: Scaffold(body: TextField(controller: controller)),
          ),
        ),
      );
      await tester.enterText(find.byType(TextField), 'Unsent enquiry');
      available = false;
      await connection.check();
      await tester.pumpAndSettle();
      expect(find.text('No internet connection'), findsOneWidget);
      expect(backHandling.last, isTrue);
      expect(find.byType(TextField), findsNothing);
      expect(controller.text, 'Unsent enquiry');
      await tester.tap(find.text('Retry'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Still unable to connect'), findsOneWidget);
      available = true;
      await tester.tap(find.text('Retry'));
      await tester.pumpAndSettle();
      expect(find.byType(NoInternetScreen), findsNothing);
      expect(find.byType(TextField), findsOneWidget);
      expect(controller.text, 'Unsent enquiry');
      expect(backHandling.last, isFalse);
    },
  );

  for (final size in [const Size(320, 568), const Size(640, 360)]) {
    testWidgets('offline page scrolls on $size at double text size', (
      tester,
    ) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      var retries = 0;
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: NoInternetScreen(
            issue: ConnectionIssue.offline,
            retryFailed: true,
            onRetry: () => retries++,
          ),
        ),
      );
      await tester.ensureVisible(find.text('Retry'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Retry'));
      expect(retries, 1);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('retry stays disabled while a connection check is running', (
    tester,
  ) async {
    final response = Completer<void>();
    final connection = ConnectionProvider(
      checkNetwork: () async => true,
      networkChanges: const Stream.empty(),
      probe: () => response.future,
    );
    addTearDown(connection.dispose);
    connection.reportFailure();
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: connection,
        child: MaterialApp(
          theme: AppTheme.light,
          builder: (context, child) => ConnectionGuard(child: child!),
          home: const Scaffold(body: Text('Original page')),
        ),
      ),
    );
    await tester.tap(find.text('Retry'));
    await tester.pump();
    expect(find.text('Checking connection...'), findsOneWidget);
    expect(
      tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
      isNull,
    );
    response.complete();
    await tester.pumpAndSettle();
    expect(find.text('Original page'), findsOneWidget);
  });
}

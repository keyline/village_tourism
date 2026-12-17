import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:setu/models/app_update_policy.dart';
import 'package:setu/providers/app_update_provider.dart';
import 'package:setu/providers/connection_provider.dart';
import 'package:setu/screens/app_update/app_update_screen.dart';
import 'package:setu/theme/app_theme.dart';
import 'package:setu/widgets/app_update_guard.dart';
import 'package:setu/widgets/connection_guard.dart';

const _playLink =
    'https://play.google.com/store/apps/details?id=com.example.setu_app';

AppUpdatePolicy _required() => AppUpdatePolicy.fromJson({
  'minimum_version': '1.0.0',
  'store_url': _playLink,
}, MobilePlatform.android);

Future<void> _mount(
  WidgetTester tester, {
  required AppUpdateProvider update,
  Future<bool> Function(Uri)? openStore,
  ConnectionProvider? connection,
  double scale = 1,
}) async {
  final network =
      connection ??
      ConnectionProvider(
        checkNetwork: () async => true,
        networkChanges: const Stream.empty(),
        probe: () async {},
      );
  addTearDown(() async {
    await tester.pumpWidget(const SizedBox.shrink());
    update.dispose();
    network.dispose();
  });
  await tester.pumpWidget(
    MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: update),
        ChangeNotifierProvider.value(value: network),
      ],
      child: MaterialApp(
        theme: AppTheme.light,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: TextScaler.linear(scale)),
          child: ConnectionGuard(
            child: AppUpdateGuard(openStore: openStore, child: child!),
          ),
        ),
        home: const Scaffold(
          body: Padding(
            padding: EdgeInsets.all(16),
            child: Column(
              children: [
                Text('Existing page'),
                TextField(decoration: InputDecoration(labelText: 'Draft')),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

void main() {
  late SharedPreferences preferences;
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    preferences = await SharedPreferences.getInstance();
  });

  AppUpdateProvider create(
    Future<AppUpdatePolicy> Function(MobilePlatform) load,
  ) => AppUpdateProvider(
    platform: MobilePlatform.android,
    loadVersion: () async => '0.1.0',
    loadPolicy: load,
    preferences: preferences,
  );

  testWidgets('slow local version reads show retry and cannot reveal the app', (
    tester,
  ) async {
    var fail = true;
    final update = AppUpdateProvider(
      platform: MobilePlatform.android,
      preferences: preferences,
      loadVersion: () async {
        if (fail) return Completer<String>().future;
        return '0.1.0';
      },
      loadPolicy: (_) async => _required(),
    );
    final pending = update.check();
    await _mount(tester, update: update);
    await tester.pump(const Duration(seconds: 6));
    await pending;
    await tester.pumpAndSettle();
    expect(find.text('Unable to check app version'), findsOneWidget);
    expect(find.text('Existing page'), findsNothing);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Existing page'), findsNothing);
    fail = false;
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(find.text('Update SETU to continue'), findsOneWidget);
  });

  testWidgets(
    'Router Back cannot remove an open form underneath a required update',
    (tester) async {
      var requirement = const AppUpdatePolicy();
      final update = create((_) async => requirement);
      await update.check();
      final connection = ConnectionProvider(
        checkNetwork: () async => true,
        networkChanges: const Stream.empty(),
        probe: () async {},
      );

      final router = GoRouter(
        routes: [
          GoRoute(
            path: '/',
            builder: (_, _) => const Scaffold(body: Text('Home')),
          ),
          GoRoute(
            path: '/form',
            builder: (_, _) => const Scaffold(
              body: TextField(
                decoration: InputDecoration(labelText: 'Saved route'),
              ),
            ),
          ),
        ],
      );
      addTearDown(() async {
        await tester.pumpWidget(const SizedBox.shrink());
        router.dispose();
        update.dispose();
        connection.dispose();
      });
      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider.value(value: update),
            ChangeNotifierProvider.value(value: connection),
          ],
          child: MaterialApp.router(
            routerConfig: router,
            builder: (_, child) =>
                ConnectionGuard(child: AppUpdateGuard(child: child!)),
          ),
        ),
      );
      await tester.pumpAndSettle();
      unawaited(router.push('/form'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'Keep my draft and route');
      requirement = _required();
      await update.check(force: true);
      await tester.pumpAndSettle();
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('Update SETU to continue'), findsOneWidget);
      requirement = const AppUpdatePolicy();
      await update.check(force: true);
      await tester.pumpAndSettle();
      expect(router.state.matchedLocation, '/form');
      expect(find.text('Keep my draft and route'), findsOneWidget);
    },
  );

  testWidgets(
    'startup is covered and required update cannot be dismissed by Back',
    (tester) async {
      final nativeBack = <bool>[];
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'SystemNavigator.setFrameworkHandlesBack') {
            nativeBack.add(call.arguments as bool);
          }
          return null;
        },
      );
      final response = Completer<AppUpdatePolicy>();
      final update = create((_) => response.future);
      final pending = update.check();
      await _mount(tester, update: update);
      await tester.pump();
      expect(find.text('Checking app version...'), findsNothing);
      expect(find.text('SETU'), findsOneWidget);
      expect(find.text('Existing page'), findsNothing);
      response.complete(_required());
      await pending;
      await tester.pumpAndSettle();
      expect(find.text('Update SETU to continue'), findsOneWidget);
      expect(find.text('Update now'), findsOneWidget);
      expect(find.text('Skip'), findsNothing);
      expect(find.text('Later'), findsNothing);
      expect(nativeBack, contains(true));
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('Update SETU to continue'), findsOneWidget);
      expect(find.text('Existing page'), findsNothing);
    },
  );

  testWidgets(
    'a new minimum covers the page and preserves its draft when cleared',
    (tester) async {
      var requirement = const AppUpdatePolicy();
      final update = create((_) async => requirement);
      await update.check();
      await _mount(tester, update: update);
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'Keep this unsaved text');
      requirement = _required();
      await update.check(force: true);
      await tester.pumpAndSettle();
      expect(find.text('Existing page'), findsNothing);
      expect(find.byType(TextField), findsNothing);
      requirement = const AppUpdatePolicy();
      await tester.tap(find.text('Check again'));
      await tester.pumpAndSettle();
      expect(find.text('Existing page'), findsOneWidget);
      expect(find.text('Keep this unsaved text'), findsOneWidget);
    },
  );

  testWidgets(
    'store button opens the configured URL and cannot dismiss the gate',
    (tester) async {
      final update = create((_) async => _required());
      await update.check();
      Uri? opened;
      await _mount(
        tester,
        update: update,
        openStore: (uri) async {
          opened = uri;
          return true;
        },
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Update now'));
      await tester.pumpAndSettle();
      expect(opened.toString(), _playLink);
      expect(find.text('Update SETU to continue'), findsOneWidget);
      expect(find.text('Existing page'), findsNothing);
    },
  );

  testWidgets(
    'store and policy failures provide retry without releasing the gate',
    (tester) async {
      var fail = false;
      final update = create((_) async {
        if (fail) throw StateError('offline');
        return _required();
      });
      await update.check();
      await _mount(tester, update: update, openStore: (_) async => false);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Update now'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Unable to open the store'), findsOneWidget);
      fail = true;
      await tester.tap(find.text('Check again'));
      await tester.pumpAndSettle();
      expect(
        find.textContaining('The required update still applies.'),
        findsOneWidget,
      );
      expect(find.text('Update SETU to continue'), findsOneWidget);
      expect(find.text('Existing page'), findsNothing);
    },
  );

  testWidgets(
    'returning from the store refreshes a required policy immediately',
    (tester) async {
      var calls = 0;
      final update = create((_) async {
        calls++;
        return _required();
      });
      await update.check();
      await _mount(tester, update: update);
      await tester.pumpAndSettle();
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();
      expect(calls, 2);
      expect(find.text('Update SETU to continue'), findsOneWidget);
    },
  );

  testWidgets(
    'connection screen takes priority and recovery restores the update requirement',
    (tester) async {
      var available = true;
      final network = ConnectionProvider(
        checkNetwork: () async => available,
        networkChanges: const Stream.empty(),
        probe: () async {},
      );
      final update = create((_) async => _required());
      await update.check();
      await _mount(tester, update: update, connection: network);
      await tester.pumpAndSettle();
      available = false;
      await network.check();
      await tester.pumpAndSettle();
      expect(find.text('No internet connection'), findsOneWidget);
      expect(find.text('Update now'), findsNothing);
      available = true;
      await network.retry();
      await tester.pumpAndSettle();
      expect(find.text('Update SETU to continue'), findsOneWidget);
      expect(find.text('Existing page'), findsNothing);
    },
  );

  for (final size in [
    const Size(390, 844),
    const Size(320, 640),
    const Size(640, 360),
  ]) {
    testWidgets('required update remains usable at $size with large text', (
      tester,
    ) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: const TextScaler.linear(2)),
            child: child!,
          ),
          home: AppUpdateScreen(
            installedVersion: '0.1.0',
            minimumVersion: '1.0.0',
            onUpdate: () async => true,
            onCheck: () {},
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Update now'));
      await tester.tap(find.text('Update now'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Check again'));
      expect(tester.takeException(), isNull);
    });
  }
}

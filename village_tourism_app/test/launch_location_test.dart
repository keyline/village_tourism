import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:setu/providers/tourist_catalog_provider.dart';
import 'package:setu/screens/explore/widgets/tourist_catalog_view.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'helpers/catalog_test_helpers.dart';
import 'helpers/fake_tourist_catalog_repository.dart';
import 'listing_coordinates_test.dart' show FakeGps;

class _PendingGps extends FakeGps {
  final ready = Completer<void>();

  @override
  Future<Position> getCurrentPosition({
    LocationSettings? locationSettings,
  }) async {
    await ready.future;
    return super.getCurrentPosition(locationSettings: locationSettings);
  }
}

class _TimedOutGps extends FakeGps {
  @override
  Future<Position> getCurrentPosition({LocationSettings? locationSettings}) =>
      Future.error(TimeoutException('Location timed out'));
}

void main() {
  late GeolocatorPlatform originalGps;
  late FakeGps gps;
  late SharedPreferences preferences;

  setUp(() async {
    originalGps = GeolocatorPlatform.instance;
    gps = FakeGps();
    GeolocatorPlatform.instance = gps;
    SharedPreferences.setMockInitialValues({
      TouristCatalogProvider.locationPreferenceKey: jsonEncode({
        'state': 'odisha',
        'district': '42',
        'village': '41',
      }),
    });
    preferences = await SharedPreferences.getInstance();
  });

  tearDown(() {
    GeolocatorPlatform.instance = originalGps;
  });

  Future<void> returnFromSettings(WidgetTester tester) async {
    for (final state in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
    await tester.pumpAndSettle();
  }

  TouristCatalogProvider catalog(WidgetTester tester) => tester
      .element(find.byType(TouristCatalogView).first)
      .read<TouristCatalogProvider>();

  testWidgets('cold launch automatically uses an already allowed location', (
    tester,
  ) async {
    final repository = FakeTouristCatalogRepository();
    await pumpCatalog(tester, repository, preferences: preferences);

    expect(catalog(tester).nearMe, isTrue);
    expect(gps.calls, ['enabled', 'check', 'position']);
    expect(catalog(tester).directory.state?.id, 'odisha');
    expect(catalog(tester).directory.village?.id, '41');
    expect(repository.calls, contains(containsPair('radius_km', 50)));
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'denial falls back and does not prompt again on another cold launch',
    (tester) async {
      gps.permission = LocationPermission.denied;
      gps.requested = LocationPermission.denied;
      await pumpCatalog(
        tester,
        FakeTouristCatalogRepository(),
        preferences: preferences,
      );
      expect(gps.calls, ['enabled', 'check', 'request']);
      expect(catalog(tester).nearMe, isFalse);
      expect(catalog(tester).directory.village?.id, '41');
      expect(catalog(tester).items, isNotEmpty);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpAndSettle();
      gps.calls.clear();
      await pumpCatalog(
        tester,
        FakeTouristCatalogRepository(),
        preferences: preferences,
      );
      expect(gps.calls, ['enabled', 'check']);
      expect(catalog(tester).nearMe, isFalse);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpAndSettle();
      gps.calls.clear();
      gps.permission = LocationPermission.whileInUse;
      await pumpCatalog(
        tester,
        FakeTouristCatalogRepository(),
        preferences: preferences,
      );
      expect(gps.calls, ['enabled', 'check', 'position']);
      expect(catalog(tester).nearMe, isTrue);
    },
  );

  testWidgets(
    'Home stays usable and a manual area choice cancels a pending fix',
    (tester) async {
      final pending = _PendingGps();
      GeolocatorPlatform.instance = pending;
      await pumpCatalog(
        tester,
        FakeTouristCatalogRepository(),
        preferences: preferences,
      );
      expect(catalog(tester).isFindingLocation, isTrue);
      expect(catalog(tester).items, isNotEmpty);
      expect(find.byTooltip('Filters'), findsOneWidget);

      await chooseCatalogLocation(tester, 'state', 'jharkhand');
      pending.ready.complete();
      await tester.pumpAndSettle();

      expect(catalog(tester).directory.state?.id, 'jharkhand');
      expect(catalog(tester).nearMe, isFalse);
      expect(catalog(tester).isFindingLocation, isFalse);
      expect(catalog(tester).locationError, isNull);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('manual mode survives tab changes and background resume', (
    tester,
  ) async {
    await pumpCatalog(
      tester,
      FakeTouristCatalogRepository(),
      preferences: preferences,
    );
    expect(catalog(tester).nearMe, isTrue);
    await catalog(tester).useSelectedArea();
    await tester.pumpAndSettle();

    final router = GoRouter.of(tester.element(find.byType(TouristCatalogView)));
    router.go('/profile');
    await tester.pumpAndSettle();
    for (final state in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
    router.go('/explore');
    await tester.pumpAndSettle();

    expect(catalog(tester).nearMe, isFalse);
    expect(catalog(tester).directory.village?.id, '41');
    expect(gps.calls.where((call) => call == 'position'), hasLength(1));
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'Android native dialog cancellation keeps area browsing available',
    (tester) async {
      gps.enabled = false;
      await pumpCatalog(
        tester,
        FakeTouristCatalogRepository(),
        preferences: preferences,
      );

      expect(gps.calls, ['enabled', 'check', 'position']);
      expect(catalog(tester).nearMe, isFalse);
      expect(catalog(tester).items, isNotEmpty);
      expect(catalog(tester).directory.village?.id, '41');
      expect(catalog(tester).locationServicesDisabled, isTrue);
      expect(find.byType(AlertDialog), findsNothing);
      await returnFromSettings(tester);
      expect(gps.calls.where((call) => call == 'position'), hasLength(1));

      gps.resolveServices = true;
      await catalog(tester).useCurrentLocation();
      await tester.pumpAndSettle();
      expect(catalog(tester).nearMe, isTrue);
      expect(catalog(tester).locationServicesDisabled, isFalse);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('iOS Not now keeps selected area and does not prompt on resume', (
    tester,
  ) async {
    gps.enabled = false;
    await pumpCatalog(
      tester,
      FakeTouristCatalogRepository(),
      preferences: preferences,
    );

    expect(find.text('Turn on location'), findsOneWidget);
    expect(gps.calls, ['enabled']);
    await tester.tap(find.text('Not now'));
    await tester.pumpAndSettle();
    await returnFromSettings(tester);

    expect(find.byType(AlertDialog), findsNothing);
    expect(catalog(tester).nearMe, isFalse);
    expect(catalog(tester).items, isNotEmpty);
    expect(catalog(tester).directory.village?.id, '41');
    expect(gps.calls, ['enabled']);
    expect(tester.takeException(), isNull);
  }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));

  testWidgets('iOS Settings return retries once without another dialog', (
    tester,
  ) async {
    gps.enabled = false;
    await pumpCatalog(
      tester,
      FakeTouristCatalogRepository(),
      preferences: preferences,
    );
    await tester.tap(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.text('Open Settings'),
      ),
    );
    await tester.pumpAndSettle();
    expect(gps.calls, ['enabled', 'settings']);

    await returnFromSettings(tester);
    expect(find.byType(AlertDialog), findsNothing);
    expect(gps.calls, ['enabled', 'settings', 'enabled']);
    await returnFromSettings(tester);
    expect(gps.calls, ['enabled', 'settings', 'enabled']);

    final settings = find.widgetWithText(TextButton, 'Open Settings');
    await tester.scrollUntilVisible(
      settings,
      200,
      scrollable: find
          .byWidgetPredicate(
            (widget) =>
                widget is Scrollable &&
                axisDirectionToAxis(widget.axisDirection) == Axis.vertical,
          )
          .first,
    );
    await tester.tap(settings);
    await tester.pumpAndSettle();
    gps.enabled = true;
    gps.permission = LocationPermission.denied;
    await returnFromSettings(tester);
    expect(catalog(tester).nearMe, isTrue);
    expect(catalog(tester).locationServicesDisabled, isFalse);
    expect(gps.calls.sublist(gps.calls.length - 4), [
      'enabled',
      'check',
      'request',
      'position',
    ]);
    expect(tester.takeException(), isNull);
  }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));

  testWidgets('manual area selection cancels the retry after iOS Settings', (
    tester,
  ) async {
    gps.enabled = false;
    await pumpCatalog(
      tester,
      FakeTouristCatalogRepository(),
      preferences: preferences,
    );
    await tester.tap(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.text('Open Settings'),
      ),
    );
    await tester.pumpAndSettle();
    await catalog(tester).useSelectedArea();
    await tester.pumpAndSettle();
    gps.enabled = true;
    await returnFromSettings(tester);

    expect(catalog(tester).nearMe, isFalse);
    expect(gps.calls, ['enabled', 'settings']);
    expect(tester.takeException(), isNull);
  }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));

  testWidgets('iOS Settings launch failure keeps browsing usable', (
    tester,
  ) async {
    gps.enabled = false;
    gps.settingsOpened = false;
    await pumpCatalog(
      tester,
      FakeTouristCatalogRepository(),
      preferences: preferences,
    );
    await tester.tap(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.text('Open Settings'),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      find.text('Open your phone’s Settings to enable location.'),
      findsOneWidget,
    );
    await returnFromSettings(tester);
    expect(gps.calls, ['enabled', 'settings']);
    expect(catalog(tester).items, isNotEmpty);
    expect(tester.takeException(), isNull);
  }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));

  testWidgets('location timeout leaves regional browsing available', (
    tester,
  ) async {
    GeolocatorPlatform.instance = _TimedOutGps();
    await pumpCatalog(
      tester,
      FakeTouristCatalogRepository(),
      preferences: preferences,
    );

    expect(catalog(tester).nearMe, isFalse);
    expect(catalog(tester).isFindingLocation, isFalse);
    expect(catalog(tester).items, isNotEmpty);
    expect(catalog(tester).directory.village?.id, '41');
    expect(catalog(tester).locationError, isNotNull);
    expect(tester.takeException(), isNull);
  });
}

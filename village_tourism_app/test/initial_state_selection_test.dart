import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:setu/app.dart';
import 'package:setu/providers/app_session_provider.dart';
import 'package:setu/providers/tourist_catalog_provider.dart';
import 'package:setu/providers/villager_onboarding_provider.dart';
import 'package:setu/screens/explore/widgets/explore_brand_header.dart';
import 'package:setu/theme/heritage_theme.dart';

import 'helpers/catalog_test_helpers.dart';
import 'helpers/fake_location_repository.dart';
import 'helpers/fake_listing_repository.dart';
import 'helpers/fake_tourist_catalog_repository.dart';
import 'helpers/fake_tourist_repository.dart';
import 'helpers/fake_villager_content_repository.dart';
import 'helpers/fake_villager_repository.dart';
import 'listing_coordinates_test.dart' show FakeGps;

void main() {
  Future<void> mount(
    WidgetTester tester,
    SharedPreferences preferences, {
    FakeLocationRepository? locations,
  }) async {
    await tester.pumpWidget(
      TourismApp(
        preferences: preferences,
        locationRepository: locations ?? FakeLocationRepository(),
        catalogRepository: FakeTouristCatalogRepository(),
        touristRepository: FakeTouristRepository(),
        contentRepository: FakeVillagerContentRepository(),
        villagerRepository: FakeVillagerRepository(),
        listingRepository: FakeListingRepository(),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('automatic location waits until the initial state is confirmed', (
    tester,
  ) async {
    final original = GeolocatorPlatform.instance;
    final gps = FakeGps()..permission = LocationPermission.denied;
    GeolocatorPlatform.instance = gps;
    addTearDown(() => GeolocatorPlatform.instance = original);
    SharedPreferences.setMockInitialValues({});
    final preferences = await SharedPreferences.getInstance();
    await mount(tester, preferences);
    expect(find.text('Choose your state'), findsOneWidget);
    expect(gps.calls, isEmpty);

    await tester.tap(find.byKey(const ValueKey('initial-state-jharkhand')));
    await tester.pumpAndSettle();
    expect(gps.calls, isEmpty);
    await tester.tap(find.widgetWithText(FilledButton, 'Continue'));
    await tester.pumpAndSettle();

    expect(find.text('Choose your state'), findsNothing);
    expect(gps.calls, ['enabled', 'check', 'request', 'position']);
    final catalog = tester
        .element(find.byType(ExploreBrandHeader))
        .read<TouristCatalogProvider>();
    expect(catalog.nearMe, isTrue);
    expect(catalog.directory.state?.id, 'jharkhand');
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'first launch requires a choice and remembers it after logout and restart',
    (tester) async {
      final preferences = await SharedPreferences.getInstance();
      await mount(tester, preferences);
      expect(find.text('Choose your state'), findsOneWidget);
      expect(find.byType(ExploreBrandHeader), findsNothing);
      expect(
        tester
            .widget<FilledButton>(find.widgetWithText(FilledButton, 'Continue'))
            .onPressed,
        isNull,
      );
      expect(find.byIcon(Icons.radio_button_checked), findsNothing);
      await tester.tap(find.byKey(const ValueKey('initial-state-jharkhand')));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Continue'));
      await tester.pumpAndSettle();
      expect(find.text('Choose your state'), findsNothing);
      var context = tester.element(find.byType(ExploreBrandHeader));
      expect(HeritageIdentity.of(context), HeritageRegion.jharkhand);
      expect(
        jsonDecode(
          preferences.getString(TouristCatalogProvider.locationPreferenceKey)!,
        )['state'],
        'jharkhand',
      );
      final owner = context.read<VillagerOnboardingProvider>();
      expect(await owner.requestCode('9000000003'), isNull);
      expect(await owner.verifyCode('123456'), isNull);
      await tester.pumpAndSettle();
      context = tester.element(find.byType(ExploreBrandHeader));
      expect(HeritageIdentity.of(context), HeritageRegion.odisha);
      final router = GoRouter.of(context);
      context.read<AppSessionProvider>().signOut();
      router.go('/profile');
      await tester.pumpAndSettle();
      expect(find.text('Choose your state'), findsNothing);
      expect(
        HeritageIdentity.of(tester.element(find.byType(ExploreBrandHeader))),
        HeritageRegion.jharkhand,
      );
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpAndSettle();
      await mount(tester, preferences);
      expect(find.text('Choose your state'), findsNothing);
      expect(
        HeritageIdentity.of(tester.element(find.byType(ExploreBrandHeader))),
        HeritageRegion.jharkhand,
      );
      await chooseCatalogLocation(tester, 'state', 'odisha');
      expect(
        HeritageIdentity.of(tester.element(find.byType(ExploreBrandHeader))),
        HeritageRegion.odisha,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('even a single available state requires an explicit choice', (
    tester,
  ) async {
    final preferences = await SharedPreferences.getInstance();
    final locations = FakeLocationRepository();
    locations.states = [locations.states.first];
    await mount(tester, preferences, locations: locations);
    expect(
      find.descendant(
        of: find.byKey(ValueKey('initial-state-${locations.states.first.id}')),
        matching: find.byIcon(Icons.radio_button_checked),
      ),
      findsNothing,
    );
    expect(
      tester
          .widget<FilledButton>(find.widgetWithText(FilledButton, 'Continue'))
          .onPressed,
      isNull,
    );
    expect(
      preferences.getString(TouristCatalogProvider.locationPreferenceKey),
      isNull,
    );
    await tester.tap(
      find.byKey(ValueKey('initial-state-${locations.states.first.id}')),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Continue'));
    await tester.pumpAndSettle();
    expect(find.text('Choose your state'), findsNothing);
    expect(
      jsonDecode(
        preferences.getString(TouristCatalogProvider.locationPreferenceKey)!,
      )['state'],
      locations.states.first.id,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('existing saved state skips first-launch selection', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({
      TouristCatalogProvider.locationPreferenceKey: '{"state":"odisha"}',
    });
    final preferences = await SharedPreferences.getInstance();
    await mount(tester, preferences);
    expect(find.text('Choose your state'), findsNothing);
    expect(
      HeritageIdentity.of(tester.element(find.byType(ExploreBrandHeader))),
      HeritageRegion.odisha,
    );
  });

  testWidgets('state loading failure can retry without revealing browsing', (
    tester,
  ) async {
    final preferences = await SharedPreferences.getInstance();
    final locations = FakeLocationRepository()
      ..statesLoader = () async => throw StateError('offline');
    await mount(tester, preferences, locations: locations);
    expect(find.text('Choose your state'), findsOneWidget);
    expect(find.byType(ExploreBrandHeader), findsNothing);
    expect(find.text('Try again'), findsOneWidget);
    locations.statesLoader = null;
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('initial-state-odisha')), findsOneWidget);
    expect(find.byType(ExploreBrandHeader), findsNothing);
  });

  testWidgets(
    'first-launch state selection fits a small screen with larger text',
    (tester) async {
      tester.view.physicalSize = const Size(320, 480);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final preferences = await SharedPreferences.getInstance();
      await preferences.setBool('larger_text', true);
      await mount(tester, preferences);
      await tester.ensureVisible(
        find.byKey(const ValueKey('initial-state-odisha')),
      );
      await tester.tap(find.byKey(const ValueKey('initial-state-odisha')));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Continue'));
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();
      expect(find.text('Choose your state'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );
}

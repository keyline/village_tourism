import 'helpers/fake_location_repository.dart';
import 'helpers/fake_tourist_catalog_repository.dart';
import 'helpers/fake_tourist_repository.dart';
import 'helpers/fake_villager_content_repository.dart';
import 'helpers/fake_listing_repository.dart';
import 'helpers/fake_villager_repository.dart';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:setu/app.dart';
import 'package:setu/data/demo_listings.dart';
import 'package:setu/providers/app_preferences_provider.dart';
import 'package:setu/providers/villager_onboarding_provider.dart';
import 'package:setu/screens/settings/settings_screen.dart';
import 'package:setu/theme/app_theme.dart';
import 'package:setu/widgets/app_display_settings.dart';

void main() async {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    final loader = FontLoader(AppTheme.fontFamily);
    for (final weight in ['Regular', 'Medium', 'SemiBold', 'Bold']) {
      loader.addFont(rootBundle.load('assets/fonts/Manrope-$weight.ttf'));
    }
    await loader.load();
    final regionalLoader = FontLoader(AppTheme.jharkhandFontFamily);
    for (final weight in ['Regular', 'Medium', 'SemiBold', 'Bold']) {
      regionalLoader.addFont(
        rootBundle.load('assets/fonts/IBMPlexSerif-$weight.ttf'),
      );
    }
    await regionalLoader.load();
    await (FontLoader(
      AppTheme.headingFontFamily,
    )..addFont(rootBundle.load('assets/fonts/Lora.ttf'))).load();
  });

  testWidgets('device font size and bold text cannot change app typography', (
    tester,
  ) async {
    tester.platformDispatcher.defaultRouteNameTestValue = '/settings';
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(
          boldText: true,
          disableAnimations: true,
        );
    addTearDown(tester.platformDispatcher.clearDefaultRouteNameTestValue);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpWidget(
      TourismApp(
        catalogRepository: FakeTouristCatalogRepository(),
        locationRepository: FakeLocationRepository(),
        touristRepository: FakeTouristRepository(),
        contentRepository: FakeVillagerContentRepository(),
        villagerRepository: FakeVillagerRepository(),
        listingRepository: FakeListingRepository(),
      ),
    );
    await tester.pumpAndSettle();

    for (final deviceScale in [0.7, 1.0, 2.5]) {
      tester.platformDispatcher.textScaleFactorTestValue = deviceScale;
      await tester.pumpAndSettle();
      final context = tester.element(find.text('Larger text'));
      final media = MediaQuery.of(context);
      expect(media.textScaler.scale(12), 12);
      expect(media.boldText, isFalse);
      expect(media.disableAnimations, isTrue);
      expect(
        Theme.of(context).textTheme.bodyMedium!.fontFamily,
        AppTheme.jharkhandFontFamily,
      );
      expect(
        Theme.of(context).textTheme.titleMedium!.fontFamily,
        AppTheme.jharkhandFontFamily,
      );
      expect(Theme.of(context).textTheme.bodyMedium!.fontSize, 12);
      expect(Theme.of(context).colorScheme.primary, const Color(0xFF92411A));
      expect(
        (Theme.of(context).inputDecorationTheme.enabledBorder!
                as OutlineInputBorder)
            .borderSide
            .color,
        const Color(0xFF92411A),
      );
      expect(
        Theme.of(context).filledButtonTheme.style!.backgroundColor!.resolve({}),
        const Color(0xFF92411A),
      );
      final preferences = context.read<AppPreferencesProvider>();
      preferences.setLargerText(true);
      await tester.pumpAndSettle();
      expect(MediaQuery.textScalerOf(context).scale(12), closeTo(13.8, 0.001));
      preferences.setLargerText(false);
      await tester.pumpAndSettle();
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'device text-style overrides are removed while safe areas and keyboard insets are kept',
    (tester) async {
      final preferences = AppPreferencesProvider(null);
      addTearDown(preferences.dispose);
      const data = MediaQueryData(
        textScaler: TextScaler.linear(2),
        boldText: true,
        padding: EdgeInsets.only(top: 24),
        viewInsets: EdgeInsets.only(bottom: 200),
        letterSpacingOverride: 4,
        wordSpacingOverride: 8,
        lineHeightScaleFactorOverride: 2,
        paragraphSpacingOverride: 20,
      );
      late MediaQueryData actual;
      await tester.pumpWidget(
        ChangeNotifierProvider.value(
          value: preferences,
          child: MediaQuery(
            data: data,
            child: AppDisplaySettings(
              child: Builder(
                builder: (context) {
                  actual = MediaQuery.of(context);
                  return const SizedBox();
                },
              ),
            ),
          ),
        ),
      );
      expect(actual.textScaler.scale(12), 12);
      expect(actual.boldText, isFalse);
      expect(actual.letterSpacingOverride, isNull);
      expect(actual.wordSpacingOverride, isNull);
      expect(actual.lineHeightScaleFactorOverride, isNull);
      expect(actual.paragraphSpacingOverride, isNull);
      expect(actual.padding, data.padding);
      expect(actual.viewInsets, data.viewInsets);
    },
  );

  testWidgets(
    'bundled app fonts fit main tourist and villager screens at compact width',
    (tester) async {
      tester.view.physicalSize = const Size(320, 700);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.defaultRouteNameTestValue = '/settings';
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.platformDispatcher.clearDefaultRouteNameTestValue);
      await tester.pumpWidget(
        TourismApp(
          catalogRepository: FakeTouristCatalogRepository(),
          locationRepository: FakeLocationRepository(),
          touristRepository: FakeTouristRepository(),
          contentRepository: FakeVillagerContentRepository(),
          villagerRepository: FakeVillagerRepository(),
          listingRepository: FakeListingRepository(),
        ),
      );
      await tester.pumpAndSettle();
      final context = tester.element(find.byType(SettingsScreen));
      final router = GoRouter.of(context);
      final villager = context.read<VillagerOnboardingProvider>();
      context.read<AppPreferencesProvider>().setLargerText(true);
      for (final path in [
        '/explore',
        '/search',
        '/villages',
        '/listings/${demoListings.first.id}',
        '/profile',
      ]) {
        router.go(path);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: path);
      }
      await villager.requestCode('9000000003');
      await villager.verifyCode('123456');
      for (final path in [
        '/villager/workspace',
        '/villager/workspace/listings/new',
        '/villager/profile',
        '/notifications',
      ]) {
        router.go(path);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: path);
      }
    },
  );
}

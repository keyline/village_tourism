import 'helpers/fake_location_repository.dart';
import 'helpers/fake_tourist_catalog_repository.dart';
import 'helpers/fake_tourist_repository.dart';
import 'helpers/fake_villager_content_repository.dart';
import 'helpers/fake_listing_repository.dart';
import 'helpers/fake_villager_repository.dart';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:setu/app.dart';
import 'package:setu/data/demo_listings.dart';
import 'package:setu/providers/app_preferences_provider.dart';
import 'package:setu/providers/app_session_provider.dart';
import 'package:setu/providers/notifications_provider.dart';
import 'package:setu/providers/tourist_session_provider.dart';
import 'package:setu/providers/tourist_activity_provider.dart';
import 'package:setu/providers/villager_onboarding_provider.dart';
import 'package:setu/screens/settings/settings_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'helpers/tourist_action_helpers.dart';

void main() async {
  test(
    'new demo requests stay unread when session IDs repeat after restarting',
    () async {
      final preferences = AppPreferencesProvider(null);
      final ids = <String>[];
      for (final day in [1, 2]) {
        final tourist = testTouristProvider();
        final villager = testVillagerProvider();
        final session = AppSessionProvider(tourist, villager);
        await tourist.requestCode('mira@example.com');
        await tourist.verifyCode('123456');
        final activities = TouristActivityProvider(
          tourist,
          now: () => DateTime(2026, 12, day),
        );
        final workspace = testWorkspaceProvider(villager, activities);
        final feed = NotificationsProvider(session, activities, workspace);
        activities.submit(
          listing: demoListings.first,
          name: 'Mira',
          phone: '',
          message: 'Please share details about this craft.',
        );
        final item = feed.items.single;
        expect(preferences.isRead(feed.account, item.id), isFalse);
        preferences.markRead(feed.account, [item.id]);
        ids.add(item.id);
        feed.dispose();
        workspace.dispose();
        activities.dispose();
        session.dispose();
        tourist.dispose();
        villager.dispose();
      }
      expect(ids.toSet(), hasLength(2));
      preferences.dispose();
    },
  );
  testWidgets(
    'notifications are scoped to role and account; reading them persists independently',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      final preferences = await SharedPreferences.getInstance();
      await tester.pumpWidget(
        TourismApp(
          catalogRepository: FakeTouristCatalogRepository(),
          locationRepository: FakeLocationRepository(),
          touristRepository: FakeTouristRepository(),
          contentRepository: FakeVillagerContentRepository(),
          villagerRepository: FakeVillagerRepository(),
          listingRepository: FakeListingRepository(),
          preferences: preferences,
        ),
      );
      await tester.pumpAndSettle();
      final context = tester.element(find.byType(Scaffold).first);
      final session = context.read<AppSessionProvider>();
      final tourist = context.read<TouristSessionProvider>();
      final villager = context.read<VillagerOnboardingProvider>();
      final feed = context.read<NotificationsProvider>();
      final settings = context.read<AppPreferencesProvider>();
      final router = GoRouter.of(context);
      router.go('/notifications');
      await tester.pumpAndSettle();
      expect(find.text('Sign in to see your updates'), findsOneWidget);
      await tourist.requestCode('mira@example.com');
      await tourist.verifyCode('123456');
      await tester.pumpAndSettle();
      expect(find.text('Your host replied'), findsOneWidget);
      expect(
        feed.items.every((item) => !item.id.startsWith('listing:')),
        isTrue,
      );
      await tapVisible(tester, find.text('Mark all read'));
      expect(find.text('Unread (0)'), findsOneWidget);
      final touristAccount = feed.account;
      final touristId = feed.items.single.id;
      await tapVisible(tester, find.text('Your host replied'));
      expect(find.text('Host reply'), findsOneWidget);
      session.signOut();
      await villager.requestCode('9000000003');
      await villager.verifyCode('123456');
      router.go('/notifications');
      await tester.pumpAndSettle();
      expect(feed.items.any((item) => item.id.startsWith('listing:')), isTrue);
      expect(find.text('Your host replied'), findsNothing);
      expect(settings.isRead(feed.account, touristId), isFalse);
      await tapVisible(tester, find.text('Mark all read'));
      await tapVisible(tester, find.text('Unread (0)'));
      expect(find.text('You’re all caught up'), findsOneWidget);
      await settings.retrySave();
      final restored = AppPreferencesProvider(preferences);
      expect(restored.isRead(touristAccount, touristId), isTrue);
      restored.dispose();
      session.signOut();
      await villager.requestCode('9000000001');
      await villager.verifyCode('123456');
      router.go('/notifications');
      await tester.pumpAndSettle();
      expect(feed.items, hasLength(1));
      expect(
        find.text('Villager application · Pending review'),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    },
  );

  for (final size in [
    const Size(320, 700),
    const Size(390, 844),
    const Size(640, 360),
    const Size(1024, 768),
  ]) {
    testWidgets(
      'shared screens fit $size with large text and role-specific navigation',
      (tester) async {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1;
        tester.platformDispatcher.textScaleFactorTestValue = 2;
        tester.platformDispatcher.defaultRouteNameTestValue = '/settings';
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        addTearDown(tester.platformDispatcher.clearDefaultRouteNameTestValue);
        SharedPreferences.setMockInitialValues({});
        final preferences = await SharedPreferences.getInstance();
        await tester.pumpWidget(
          TourismApp(
            catalogRepository: FakeTouristCatalogRepository(),
            locationRepository: FakeLocationRepository(),
            touristRepository: FakeTouristRepository(),
            contentRepository: FakeVillagerContentRepository(),
            villagerRepository: FakeVillagerRepository(),
            listingRepository: FakeListingRepository(),
            preferences: preferences,
          ),
        );
        await tester.pumpAndSettle();
        final context = tester.element(find.byType(SettingsScreen));
        final router = GoRouter.of(context);
        final settings = context.read<AppPreferencesProvider>();
        settings.setLargerText(true);
        settings.setReduceMotion(true);
        await tester.pumpAndSettle();
        expect(
          MediaQuery.textScalerOf(tester.element(find.text('Larger text')))
              .scale(12),
          closeTo(13.8, 0.001),
        );
        expect(
          MediaQuery.disableAnimationsOf(
            tester.element(find.text('Larger text')),
          ),
          isTrue,
        );
        expect(tester.takeException(), isNull);
        await tapVisible(tester, find.text('About SETU'));
        expect(find.text('Accounts & privacy'), findsOneWidget);
        expect(tester.takeException(), isNull);
        final session = context.read<VillagerOnboardingProvider>();
        await session.requestCode('9000000003');
        await session.verifyCode('123456');
        router.go('/notifications');
        await tester.pumpAndSettle();
        expect(find.text('New enquiry'), findsWidgets);
        expect(find.byType(NavigationBar), findsNothing);
        expect(tester.takeException(), isNull);
        router.go('/villager/profile');
        await tester.pumpAndSettle();
        await tapVisible(tester, find.text('Settings'));
        expect(find.byType(SettingsScreen), findsOneWidget);
        expect(tester.takeException(), isNull);
        await settings.retrySave();
        final restored = AppPreferencesProvider(preferences);
        expect(restored.largerText, isTrue);
        expect(restored.reduceMotion, isTrue);
        restored.dispose();
      },
    );
  }
}

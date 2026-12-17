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
import 'package:setu/providers/app_preferences_provider.dart';
import 'package:setu/providers/tourist_catalog_provider.dart';
import 'package:setu/models/app_notification.dart';
import 'package:setu/models/villager_application.dart';
import 'package:setu/navigator/app_routes.dart';
import 'package:setu/providers/app_session_provider.dart';
import 'package:setu/providers/notifications_provider.dart';
import 'package:setu/providers/tourist_session_provider.dart';
import 'package:setu/providers/villager_onboarding_provider.dart';
import 'package:setu/screens/settings/settings_screen.dart';
import 'package:setu/screens/villager_workspace/villager_dashboard_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'helpers/tourist_action_helpers.dart';
import 'helpers/fake_notification_repository.dart';
import 'helpers/fake_enquiry_repository.dart';

void main() async {
  testWidgets(
    'notifications use saved role-specific read status and open the real enquiry',
    (tester) async {
      final tourists = FakeTouristRepository();
      final notifications = FakeNotificationRepository(
        identity: (token) => tourists.tokens[token] ?? token,
      );
      notifications.records['tourist:mira@example.com'] = [
        notificationFixture(),
      ];
      notifications.records['villager:9000000003'] = [
        notificationFixture(id: 2, host: true),
      ];
      final enquiries = FakeEnquiryRepository(
        identity: (token) => tourists.tokens[token]!,
      );
      enquiries.records.add(enquiryFixture(email: 'mira@example.com'));
      await tester.pumpWidget(
        TourismApp(
          catalogRepository: FakeTouristCatalogRepository(),
          locationRepository: FakeLocationRepository(),
          touristRepository: tourists,
          villagerRepository: FakeVillagerRepository(),
          contentRepository: FakeVillagerContentRepository(),
          listingRepository: FakeListingRepository(),
          notificationRepository: notifications,
          enquiryRepository: enquiries,
        ),
      );
      await tester.pumpAndSettle();
      final context = tester.element(find.byType(Scaffold).first);
      final router = GoRouter.of(context);
      final session = context.read<AppSessionProvider>();
      final tourist = context.read<TouristSessionProvider>();
      final villager = context.read<VillagerOnboardingProvider>();
      final feed = context.read<NotificationsProvider>();
      router.go('/notifications');
      await tester.pumpAndSettle();
      expect(find.text('Sign in to see your updates'), findsOneWidget);
      await tourist.requestCode('mira@example.com');
      await tourist.verifyCode('123456');
      await tester.pumpAndSettle();
      expect(find.text('Reply received'), findsOneWidget);
      expect(feed.unreadCount, 1);
      await tapVisible(tester, find.text('Reply received'));
      expect(find.text('ENQ-000001'), findsOneWidget);
      expect(feed.unreadCount, 0);
      router.go('/notifications');
      await tester.pumpAndSettle();
      await tapVisible(tester, find.text('Unread (0)'));
      expect(find.text("You're all caught up"), findsOneWidget);
      session.signOut();
      await villager.requestCode('9000000003');
      await villager.verifyCode('123456');
      router.go('/notifications');
      await tester.pumpAndSettle();
      expect(find.text('Reply received'), findsNothing);
      expect(find.text('New enquiry'), findsOneWidget);
      expect(feed.unreadCount, 1);
      await tapVisible(tester, find.text('Mark all read'));
      expect(feed.unreadCount, 0);
      session.signOut();
      await tourist.requestCode('mira@example.com');
      await tourist.verifyCode('123456');
      router.go('/notifications');
      await tester.pumpAndSettle();
      expect(feed.items.single.isRead, isTrue);
      expect(feed.unreadCount, 0);
      session.signOut();
      await villager.requestCode('9000000001');
      await villager.verifyCode('123456');
      router.go('/notifications');
      await tester.pumpAndSettle();
      expect(find.text('No updates yet'), findsOneWidget);
      expect(feed.items, isEmpty);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'application review refreshes the current approval before navigating',
    (tester) async {
      final villagers = FakeVillagerRepository();
      final notifications = FakeNotificationRepository();
      notifications.records['villager:9000000001'] = [
        AppNotification(
          id: '00000000-0000-4000-8000-000000000001',
          title: 'Your application is approved',
          message: 'Open your application to see the review.',
          date: DateTime(2026, 12, 10),
          route: AppRoutes.villagerApproval,
        ),
      ];
      await tester.pumpWidget(
        TourismApp(
          catalogRepository: FakeTouristCatalogRepository(),
          locationRepository: FakeLocationRepository(),
          touristRepository: FakeTouristRepository(),
          villagerRepository: villagers,
          contentRepository: FakeVillagerContentRepository(),
          listingRepository: FakeListingRepository(),
          notificationRepository: notifications,
        ),
      );
      await tester.pumpAndSettle();
      final context = tester.element(find.byType(Scaffold).first);
      final villager = context.read<VillagerOnboardingProvider>();
      await villager.requestCode('9000000001');
      await villager.verifyCode('123456');
      final router = GoRouter.of(context);
      router.go('/notifications');
      await tester.pumpAndSettle();
      expect(villager.isApproved, isFalse);
      final pending = villagers.applications['9000000001']!;
      villagers.applications['9000000001'] = VillagerApplication(
        registration: pending.registration,
        submittedAt: pending.submittedAt,
        status: VillagerApprovalStatus.approved,
        submissionVersion: pending.submissionVersion,
      );
      await tapVisible(tester, find.text('Your application is approved'));
      expect(villager.isApproved, isTrue);
      expect(find.text('Your application is under review'), findsNothing);
      expect(find.byType(VillagerDashboardScreen), findsOneWidget);
      expect(
        notifications.records['villager:9000000001']!.single.isRead,
        isTrue,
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
        SharedPreferences.setMockInitialValues({
          TouristCatalogProvider.initialStateSelectionKey: true,
        });
        final preferences = await SharedPreferences.getInstance();
        await tester.pumpWidget(
          TourismApp(
            notificationRepository: FakeNotificationRepository()
              ..records['villager:9000000003'] = [
                notificationFixture(host: true),
              ],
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

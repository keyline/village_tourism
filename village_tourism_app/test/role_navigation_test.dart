import 'helpers/fake_tourist_catalog_repository.dart';
import 'helpers/fake_tourist_repository.dart';
import 'helpers/fake_villager_content_repository.dart';
import 'helpers/fake_listing_repository.dart';
import 'helpers/fake_villager_repository.dart';
import 'helpers/fake_location_repository.dart';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:setu/app.dart';
import 'package:setu/theme/app_theme.dart';
import 'package:setu/providers/app_session_provider.dart';
import 'package:setu/screens/main_layout/main_layout.dart';
import 'package:setu/screens/not_found/not_found_screen.dart';
import 'package:setu/screens/profile/profile_screen.dart';
import 'package:setu/screens/villager_approval/villager_approval_screen.dart';
import 'package:setu/screens/villager_profile/villager_profile_screen.dart';
import 'package:setu/screens/villager_registration/villager_registration_screen.dart';
import 'package:setu/screens/villager_sign_in/villager_sign_in_screen.dart';
import 'package:setu/screens/villager_workspace/villager_dashboard_screen.dart';

import 'helpers/tourist_access_helpers.dart';
import 'helpers/tourist_action_helpers.dart';
import 'helpers/villager_onboarding_helpers.dart';

void expectNoTouristControls() {
  expect(find.byType(MainLayout), findsNothing);
  for (final label in [
    'Explore',
    'My Activity',
    'Explore villages',
    'Keep exploring',
    'Sign in with email',
    'Register for event',
    'Send enquiry',
    'Continue as a tourist',
  ]) {
    expect(
      find.text(label),
      findsNothing,
      reason: '$label must stay hidden for a villager',
    );
  }
}

void main() {
  for (final (phone, page) in [
    ('9000000003', VillagerDashboardScreen),
    ('9000000001', VillagerApprovalScreen),
    ('9000000002', VillagerApprovalScreen),
    ('9876543210', VillagerRegistrationScreen),
  ]) {
    testWidgets(
      '$phone stays in villager screens across tourist links and sign-out',
      (tester) async {
        tester.platformDispatcher.defaultRouteNameTestValue =
            '/villager/sign-in';
        addTearDown(tester.platformDispatcher.clearDefaultRouteNameTestValue);
        await tester.pumpWidget(
          TourismApp(
            catalogRepository: FakeTouristCatalogRepository(),
            touristRepository: FakeTouristRepository(),
            contentRepository: FakeVillagerContentRepository(),
            villagerRepository: FakeVillagerRepository(),
            listingRepository: FakeListingRepository(),
            locationRepository: FakeLocationRepository(),
          ),
        );
        await tester.pumpAndSettle();
        final router = GoRouter.of(
          tester.element(find.byType(VillagerSignInScreen)),
        );
        await signInVillager(tester, phone);
        expect(find.byType(page), findsOneWidget);
        expect(
          Theme.of(tester.element(find.byType(page))).colorScheme.primary,
          phone == '9876543210' ? AppColors.forest : JharkhandColors.primary,
        );
        expectNoTouristControls();
        for (final path in [
          '/',
          '/explore',
          '/search?q=painting',
          '/villages',
          '/attractions/dalma',
          '/listings/pipili-applique',
          '/listings/pipili-applique/request',
          '/activity',
          '/activity/HOST-ENQ-1',
          '/activity/HOST-ENQ-1/confirmation',
          '/profile/edit',
          '/sign-in?returnTo=/activity',
          '/verify-email',
          '/account-role',
          '/missing',
        ]) {
          router.go(path);
          await tester.pumpAndSettle();
          expect(find.byType(page), findsOneWidget, reason: path);
          expectNoTouristControls();
        }
        router.go('/profile');
        await tester.pumpAndSettle();
        expect(find.byType(VillagerProfileScreen), findsOneWidget);
        expectNoTouristControls();
        expect(find.byType(NavigationBar), findsNothing);
        await tapVisible(tester, find.byTooltip('Back'));
        expect(find.byType(page), findsOneWidget);
        router.go('/villager/profile');
        await tester.pumpAndSettle();
        await tapVisible(tester, find.text('Sign out'));
        expect(find.byType(ProfileScreen), findsOneWidget);
        expect(find.text('Welcome, traveller'), findsOneWidget);
        expect(find.text('Home'), findsOneWidget);
        expect(find.text('My Activity'), findsOneWidget);
        router.go('/villager/workspace/listings');
        await tester.pumpAndSettle();
        expect(find.byType(VillagerSignInScreen), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets(
    'tourists keep their own navigation and cannot open villager routes',
    (tester) async {
      tester.platformDispatcher.defaultRouteNameTestValue = '/sign-in';
      addTearDown(tester.platformDispatcher.clearDefaultRouteNameTestValue);
      await tester.pumpWidget(
        TourismApp(
          catalogRepository: FakeTouristCatalogRepository(),
          touristRepository: FakeTouristRepository(),
          contentRepository: FakeVillagerContentRepository(),
          villagerRepository: FakeVillagerRepository(),
          listingRepository: FakeListingRepository(),
          locationRepository: FakeLocationRepository(),
        ),
      );
      await tester.pumpAndSettle();
      await enterEmail(tester);
      await verifyEmail(tester);
      final router = GoRouter.of(tester.element(find.byType(ProfileScreen)));
      for (final path in [
        '/account-role',
        '/villager/sign-in',
        '/villager/verify-phone',
        '/villager/register',
        '/villager/approval',
        '/villager/profile',
        '/villager/workspace',
        '/villager/workspace/listings/new',
        '/villager/workspace/listings/pattachitra/edit',
        '/villager/workspace/requests/HOST-ENQ-1',
      ]) {
        router.go(path);
        await tester.pumpAndSettle();
        expect(find.byType(ProfileScreen), findsOneWidget);
        expect(find.text('traveller@example.com'), findsOneWidget);
        expect(find.text('Villager account'), findsNothing);
        expect(find.text('My workspace'), findsNothing);
      }
      await tapVisible(tester, find.text('Home'));
      expect(find.text('Discover local experiences'), findsOneWidget);
      await tapVisible(tester, find.text('My Activity'));
      expect(find.text('Your enquiries and host replies.'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'unavailable villager pages offer a workspace action and no tourist browsing',
    (tester) async {
      tester.platformDispatcher.defaultRouteNameTestValue = '/villager/sign-in';
      addTearDown(tester.platformDispatcher.clearDefaultRouteNameTestValue);
      await tester.pumpWidget(
        TourismApp(
          catalogRepository: FakeTouristCatalogRepository(),
          touristRepository: FakeTouristRepository(),
          contentRepository: FakeVillagerContentRepository(),
          villagerRepository: FakeVillagerRepository(),
          listingRepository: FakeListingRepository(),
          locationRepository: FakeLocationRepository(),
        ),
      );
      await tester.pumpAndSettle();
      await signInVillager(tester, '9000000003');
      final router = GoRouter.of(
        tester.element(find.byType(VillagerDashboardScreen)),
      );
      router.go('/villager/workspace/listings/missing');
      await tester.pumpAndSettle();
      expect(find.byType(NotFoundScreen), findsOneWidget);
      expectNoTouristControls();
      await tapVisible(tester, find.text('Back to workspace'));
      expect(find.byType(VillagerDashboardScreen), findsOneWidget);
      final context = tester.element(find.byType(VillagerDashboardScreen));
      context.read<AppSessionProvider>().signOut();
      await tester.pumpAndSettle();
      expect(find.byType(VillagerSignInScreen), findsOneWidget);
    },
  );
}

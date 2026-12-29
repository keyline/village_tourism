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
import 'package:setu/screens/villager_approval/villager_approval_screen.dart';
import 'package:setu/screens/villager_registration/villager_registration_screen.dart';
import 'package:setu/screens/villager_sign_in/villager_sign_in_screen.dart';
import 'package:setu/providers/tourist_session_provider.dart';
import 'package:setu/providers/villager_onboarding_provider.dart';

import 'helpers/tourist_action_helpers.dart';
import 'helpers/villager_onboarding_helpers.dart';

void main() async {
  Future<void> start(WidgetTester tester) async {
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
  }

  Future<void> signOutAndOpenVillagerAccess(WidgetTester tester) async {
    await tapVisible(tester, find.text('Sign out'));
    expect(find.text('Welcome, traveller'), findsOneWidget);
    await tapVisible(tester, find.text('Enterprise account'));
    await tapVisible(tester, find.text('Continue as an enterprise'));
  }

  testWidgets(
    'sign-out allows another registration and restores the original application',
    (tester) async {
      await start(tester);
      await signInVillager(tester, '9000000001');
      await signOutAndOpenVillagerAccess(tester);
      expect(find.byType(VillagerSignInScreen), findsOneWidget);
      expect(find.text('Sita'), findsNothing);
      final router = GoRouter.of(
        tester.element(find.byType(VillagerSignInScreen)),
      );
      router.go('/villager/approval');
      await tester.pumpAndSettle();
      expect(find.byType(VillagerSignInScreen), findsOneWidget);
      await signInVillager(tester);
      expect(find.byType(VillagerRegistrationScreen), findsOneWidget);
      expect(find.text('Sita'), findsNothing);
      await fillVillagerDetails(tester, name: 'Mira');
      await selectVillagerVillage(tester);
      await tapVisible(tester, find.byKey(const Key('villager-continue')));
      expect(find.text('Mira'), findsOneWidget);
      await signOutAndOpenVillagerAccess(tester);
      await signInVillager(tester, '+91 90000 00001');
      expect(find.text('Sita'), findsOneWidget);
      expect(find.text('Mira'), findsNothing);
      expect(find.text('Pending review'), findsOneWidget);
      await signOutAndOpenVillagerAccess(tester);
      await signInVillager(tester);
      expect(find.text('Mira'), findsOneWidget);
      expect(find.text('Sita'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'rejected account edits and resubmits independently of the pending account',
    (tester) async {
      await start(tester);
      await signInVillager(tester, '9000000002');
      expect(find.text('Changes required'), findsOneWidget);
      expect(find.textContaining('postal code'), findsOneWidget);
      await tapVisible(tester, find.text('Edit and resubmit'));
      expect(find.text('Manoj'), findsOneWidget);
      expect(find.text('Amadubi'), findsOneWidget);
      await fillVillagerDetails(tester, name: 'Manoj');
      await enterRequestField(tester, 'villager-email', 'manoj@example.test');
      await tapVisible(tester, find.text('Resubmit for review'));
      expect(find.byType(VillagerApprovalScreen), findsOneWidget);
      expect(find.text('Pending review'), findsOneWidget);
      await signOutAndOpenVillagerAccess(tester);
      await signInVillager(tester, '9000000001');
      expect(find.text('Sita'), findsOneWidget);
      expect(find.text('manoj@example.test'), findsNothing);
      await signOutAndOpenVillagerAccess(tester);
      await signInVillager(tester, '9000000002');
      expect(find.text('Pending review'), findsOneWidget);
      expect(find.text('manoj@example.test'), findsOneWidget);
      expect(find.text('Edit and resubmit'), findsNothing);
    },
  );

  testWidgets(
    'tourist signs out before villager access and villager logout restores guest access',
    (tester) async {
      await start(tester);
      final session = tester
          .element(find.byType(VillagerSignInScreen))
          .read<TouristSessionProvider>();
      await session.requestCode('traveller@example.com');
      await session.verifyCode('123456');
      await tester.pumpAndSettle();
      expect(find.text('traveller@example.com'), findsOneWidget);
      final touristContext = tester.element(find.text('traveller@example.com'));
      GoRouter.of(touristContext).go('/villager/sign-in');
      await tester.pumpAndSettle();
      expect(find.byType(VillagerSignInScreen), findsNothing);
      await signOutAndOpenVillagerAccess(tester);
      await signInVillager(tester, '9000000001');
      await tapVisible(tester, find.text('Back to Profile'));
      expect(find.text('traveller@example.com'), findsNothing);
      expect(find.textContaining('Sita'), findsOneWidget);
      expect(find.text('Sign out'), findsOneWidget);
      expect(find.text('Switch enterprise account'), findsNothing);
      await tapVisible(tester, find.text('Sign out'));
      expect(session.profile, isNull);
      expect(find.text('Welcome, traveller'), findsOneWidget);
      expect(find.text('traveller@example.com'), findsNothing);
      expect(find.text('Enterprise application'), findsNothing);
      expect(find.textContaining('9000000001'), findsNothing);
      expect(find.text('Enterprise account'), findsOneWidget);
      final context = tester.element(find.text('Welcome, traveller'));
      expect(
        context.read<VillagerOnboardingProvider>().hasVerifiedPhone,
        isFalse,
      );
      GoRouter.of(context).go('/villager/workspace');
      await tester.pumpAndSettle();
      expect(find.byType(VillagerSignInScreen), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'verified new villager sees registration progress without sign-in prompts',
    (tester) async {
      await start(tester);
      await signInVillager(tester);
      GoRouter.of(tester.element(find.byType(VillagerRegistrationScreen)))
          .go('/profile');
      await tester.pumpAndSettle();
      expect(find.text('Complete enterprise registration'), findsOneWidget);
      expect(find.text('Welcome, traveller'), findsNothing);
      expect(find.text('Enterprise account'), findsNothing);
      expect(find.text('Continue as a tourist'), findsNothing);
      expect(find.text('Sign in with email'), findsNothing);
      await tapVisible(tester, find.text('Sign out'));
      expect(find.text('Welcome, traveller'), findsOneWidget);
      expect(find.text('Sign in with email'), findsOneWidget);
      expect(find.text('Enterprise account'), findsOneWidget);
      expect(find.text('Complete enterprise registration'), findsNothing);
    },
  );
}

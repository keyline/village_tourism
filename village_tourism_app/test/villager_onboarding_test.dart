import 'helpers/fake_listing_repository.dart';
import 'helpers/fake_villager_repository.dart';
import 'helpers/fake_location_repository.dart';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:setu/app.dart';
import 'package:setu/providers/location_provider.dart';
import 'package:setu/models/villager_application.dart';
import 'package:setu/screens/account_role/account_role_screen.dart';
import 'package:setu/screens/villager_approval/villager_approval_screen.dart';
import 'package:setu/screens/villager_phone_otp/villager_phone_otp_screen.dart';
import 'package:setu/screens/villager_registration/villager_registration_screen.dart';
import 'package:setu/screens/villager_sign_in/villager_sign_in_screen.dart';
import 'package:setu/screens/tourist_sign_in/tourist_sign_in_screen.dart';
import 'package:setu/providers/villager_onboarding_provider.dart';
import 'package:setu/models/villager_registration_options.dart';

import 'helpers/tourist_action_helpers.dart';
import 'helpers/villager_onboarding_helpers.dart';

void main() async {
  testWidgets(
    'server-provided type and guide choices retry after failure and submit multiple villages',
    (tester) async {
      tester.platformDispatcher.defaultRouteNameTestValue = '/villager/sign-in';
      addTearDown(tester.platformDispatcher.clearDefaultRouteNameTestValue);
      final repository = FakeVillagerRepository();
      repository.optionsLoader = () => Future.error(StateError('Offline'));
      await tester.pumpWidget(
        TourismApp(
          villagerRepository: repository,
          listingRepository: FakeListingRepository(),
          locationRepository: FakeLocationRepository(),
        ),
      );
      await tester.pumpAndSettle();
      await signInVillager(tester);
      expect(find.text('Retry options'), findsOneWidget);
      expect(
        tester
            .widget<FilledButton>(find.byKey(const Key('villager-continue')))
            .onPressed,
        isNull,
      );
      await enterRequestField(tester, 'villager-first-name', 'Sita');
      await enterRequestField(tester, 'villager-last-name', 'Das');
      repository.optionsLoader = () async => const VillagerRegistrationOptions(
        types: [
          VillagerTypeOption(
            value: 'Community guide',
            detailField: 'guide_type',
          ),
        ],
        guideTypes: ['Village heritage guide'],
      );
      await tapVisible(tester, find.text('Retry options'));
      expect(find.text('Sita'), findsOneWidget);
      await tapVisible(tester, find.byKey(const Key('villager-type')));
      expect(find.text('Guide Tour Agency'), findsNothing);
      await tapVisible(tester, find.text('Community guide').last);
      await tapVisible(tester, find.byKey(const Key('villager-continue')));
      expect(find.text('Select your guide type.'), findsOneWidget);
      await tapVisible(
        tester,
        find.byKey(const ValueKey('villager-guide-type-null')),
      );
      await tapVisible(tester, find.text('Village heritage guide').last);
      await tapVisible(
        tester,
        find.byKey(const ValueKey('villager-village-odisha')),
      );
      await enterRequestField(tester, 'villager-village-search', 'Pipili');
      expect(find.text('Raghurajpur'), findsNothing);
      await tapVisible(tester, find.widgetWithText(CheckboxListTile, 'Pipili'));
      await enterRequestField(tester, 'villager-village-search', 'Raghurajpur');
      await tapVisible(
        tester,
        find.widgetWithText(CheckboxListTile, 'Raghurajpur'),
      );
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pumpAndSettle();
      await tapVisible(
        tester,
        find.byKey(const Key('confirm-villager-villages')),
      );
      await tapVisible(tester, find.byKey(const Key('villager-continue')));
      expect(find.byType(VillagerApprovalScreen), findsOneWidget);
      final registration = repository.applications['9876543210']!.registration;
      expect(registration.name, 'Sita Das');
      expect(registration.villagerType, 'Community guide');
      expect(registration.guideType, 'Village heritage guide');
      expect(registration.villages, hasLength(2));
      expect(registration.village.name, 'Pipili');
      expect(registration.address, isEmpty);
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets(
    'Profile offers tourist and villager access without forcing sign-in',
    (tester) async {
      await tester.pumpWidget(
        TourismApp(
          villagerRepository: FakeVillagerRepository(),
          listingRepository: FakeListingRepository(),
          locationRepository: FakeLocationRepository(),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Profile'));
      await tester.pumpAndSettle();
      await tapVisible(tester, find.text('Villager account'));
      expect(find.byType(AccountRoleScreen), findsOneWidget);
      await tapVisible(tester, find.text('Continue as a tourist'));
      expect(find.byType(TouristSignInScreen), findsOneWidget);
      await tapVisible(tester, find.byTooltip('Back'));
      await tapVisible(tester, find.text('Continue as a villager'));
      expect(find.byType(VillagerSignInScreen), findsOneWidget);
    },
  );

  testWidgets(
    'new mobile verifies first and registration uses its locked number',
    (tester) async {
      tester.platformDispatcher.defaultRouteNameTestValue = '/villager/sign-in';
      addTearDown(tester.platformDispatcher.clearDefaultRouteNameTestValue);
      await tester.pumpWidget(
        TourismApp(
          villagerRepository: FakeVillagerRepository(),
          listingRepository: FakeListingRepository(),
          locationRepository: FakeLocationRepository(),
        ),
      );
      await tester.pumpAndSettle();
      await tapVisible(tester, find.text('Continue with mobile'));
      expect(
        find.text('Enter a valid 10-digit Indian mobile number.'),
        findsOneWidget,
      );
      await requestVillagerCode(tester);
      expect(find.byType(VillagerPhoneOtpScreen), findsOneWidget);
      await submitVillagerCode(tester, '000000');
      expect(find.text('Incorrect code. Please try again.'), findsOneWidget);
      await submitVillagerCode(tester);
      expect(find.byType(VillagerRegistrationScreen), findsOneWidget);
      expect(find.text('+91 9876543210'), findsOneWidget);
      final phoneField = find.descendant(
        of: find.byKey(const Key('villager-phone')),
        matching: find.byType(TextField),
      );
      expect(tester.widget<TextField>(phoneField).readOnly, isTrue);
      await tapVisible(tester, find.byKey(const Key('villager-continue')));
      expect(find.text('Enter your first name.'), findsOneWidget);
      expect(find.text('Select at least one village.'), findsOneWidget);
      expect(find.byKey(const Key('villager-address')), findsNothing);
      await fillVillagerDetails(tester);
      await selectVillagerVillage(tester);
      final context = tester.element(find.byType(VillagerRegistrationScreen));
      final location = context.read<LocationProvider>();
      await tapVisible(tester, find.byKey(const Key('villager-state')));
      await tapVisible(tester, find.text('Jharkhand').last);
      expect(find.text('Pipili, Odisha'), findsOneWidget);
      expect(location.state.id, 'odisha');
      expect(location.village, isNull);
      await selectVillagerVillage(
        tester,
        stateId: 'jharkhand',
        village: 'Amadubi',
      );
      await tapVisible(tester, find.byKey(const Key('villager-continue')));
      expect(find.byType(VillagerApprovalScreen), findsOneWidget);
      expect(find.text('Pending review'), findsOneWidget);
      expect(find.text('Amadubi, Jharkhand'), findsOneWidget);
      expect(find.text('Pipili, Odisha'), findsOneWidget);
      expect(
        find.textContaining('cannot publish listings yet'),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'changing the unverified mobile returns to the input and uses the new number',
    (tester) async {
      tester.platformDispatcher.defaultRouteNameTestValue = '/villager/sign-in';
      addTearDown(tester.platformDispatcher.clearDefaultRouteNameTestValue);
      await tester.pumpWidget(
        TourismApp(
          villagerRepository: FakeVillagerRepository(),
          listingRepository: FakeListingRepository(),
          locationRepository: FakeLocationRepository(),
        ),
      );
      await tester.pumpAndSettle();
      await requestVillagerCode(tester);
      await tapVisible(tester, find.text('Change mobile number'));
      await requestVillagerCode(tester, '9123456789');
      expect(find.byType(VillagerPhoneOtpScreen), findsOneWidget);
      expect(find.textContaining('+91 9123456789'), findsOneWidget);
      await submitVillagerCode(tester);
      expect(find.text('+91 9123456789'), findsOneWidget);
      expect(find.byType(VillagerRegistrationScreen), findsOneWidget);
    },
  );

  testWidgets('existing application stays private until phone verification', (
    tester,
  ) async {
    tester.platformDispatcher.defaultRouteNameTestValue = '/villager/sign-in';
    addTearDown(tester.platformDispatcher.clearDefaultRouteNameTestValue);
    await tester.pumpWidget(
      TourismApp(
        villagerRepository: FakeVillagerRepository(),
        listingRepository: FakeListingRepository(),
        locationRepository: FakeLocationRepository(),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Try a demo account'), findsNothing);
    await enterRequestField(tester, 'villager-login-phone', '9000000001');
    final provider = tester
        .element(find.byType(VillagerSignInScreen))
        .read<VillagerOnboardingProvider>();
    expect(provider.application, isNull);
    await tapVisible(tester, find.text('Continue with mobile'));
    expect(provider.application, isNull);
    await submitVillagerCode(tester);
    expect(find.text('Sita'), findsOneWidget);
    expect(find.text('Pending review'), findsOneWidget);
  });

  testWidgets(
    'pending application cannot bypass registration and workspace guards',
    (tester) async {
      tester.platformDispatcher.defaultRouteNameTestValue = '/villager/sign-in';
      addTearDown(tester.platformDispatcher.clearDefaultRouteNameTestValue);
      await tester.pumpWidget(
        TourismApp(
          villagerRepository: FakeVillagerRepository(),
          listingRepository: FakeListingRepository(),
          locationRepository: FakeLocationRepository(),
        ),
      );
      await tester.pumpAndSettle();
      await signInVillager(tester, '9000000001');
      final context = tester.element(find.byType(VillagerApprovalScreen));
      final provider = context.read<VillagerOnboardingProvider>();
      final router = GoRouter.of(context);
      final original = provider.application;
      expect(find.text('Preview rejection state'), findsNothing);
      expect(provider.application, same(original));
      for (final path in [
        '/villager/register',
        '/villager/verify-phone',
        '/villager/sign-in',
      ]) {
        router.go(path);
        await tester.pumpAndSettle();
        expect(find.byType(VillagerApprovalScreen), findsOneWidget);
      }
      await tapVisible(tester, find.text('Back to Profile'));
      expect(find.text('Welcome, traveller'), findsNothing);
      expect(find.textContaining('Sita \u00b7 Villager'), findsOneWidget);
      expect(find.text('Villager account'), findsNothing);
      expect(find.text('Continue as a tourist'), findsNothing);
      expect(find.text('Sign in with email'), findsNothing);
      expect(find.text('Sign out'), findsOneWidget);
      expect(find.text('Switch villager account'), findsNothing);
      expect(provider.application!.status, VillagerApprovalStatus.pending);
    },
  );

  for (final path in [
    '/villager/register',
    '/villager/verify-phone',
    '/villager/approval',
    '/villager/approval?preview=rejected',
  ]) {
    testWidgets('$path requires a verified mobile', (tester) async {
      tester.platformDispatcher.defaultRouteNameTestValue = path;
      addTearDown(tester.platformDispatcher.clearDefaultRouteNameTestValue);
      await tester.pumpWidget(
        TourismApp(
          villagerRepository: FakeVillagerRepository(),
          listingRepository: FakeListingRepository(),
          locationRepository: FakeLocationRepository(),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(VillagerSignInScreen), findsOneWidget);
      expect(find.byType(VillagerApprovalScreen), findsNothing);
      expect(find.text('Sita'), findsNothing);
      expect(find.text('Manoj'), findsNothing);
    });
  }
}

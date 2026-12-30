import 'helpers/fake_location_repository.dart';
import 'helpers/fake_tourist_catalog_repository.dart';
import 'helpers/fake_tourist_repository.dart';
import 'helpers/fake_villager_content_repository.dart';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:setu/app.dart';
import 'package:setu/screens/edit_profile/edit_profile_screen.dart';
import 'package:setu/screens/profile/profile_screen.dart';
import 'package:setu/screens/tourist_otp/tourist_otp_screen.dart';
import 'package:setu/screens/tourist_sign_in/tourist_sign_in_screen.dart';
import 'package:setu/providers/tourist_session_provider.dart';

import 'helpers/tourist_access_helpers.dart';

void main() {
  testWidgets('guest browsing stays open and profile offers optional sign-in', (
    tester,
  ) async {
    await tester.pumpWidget(
      TourismApp(
        catalogRepository: FakeTouristCatalogRepository(),
        locationRepository: FakeLocationRepository(),
        touristRepository: FakeTouristRepository(),
        contentRepository: FakeVillagerContentRepository(),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(TouristSignInScreen), findsNothing);
    await tester.enterText(find.byType(TextField), 'applique');
    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();
    expect(find.text('Welcome, traveller'), findsOneWidget);
    expect(find.text('Enterprise account'), findsOneWidget);
    await tester.tap(find.text('Sign in with email'));
    await tester.pumpAndSettle();
    expect(find.byType(TouristSignInScreen), findsOneWidget);
    await tester.tap(find.text('Continue as guest'));
    await tester.pumpAndSettle();
    expect(find.byType(TouristSignInScreen), findsNothing);
    expect(
      tester.widget<TextField>(find.byType(TextField)).controller!.text,
      'applique',
    );
  });

  testWidgets(
    'email validation, incorrect code and successful verification update Profile',
    (tester) async {
      tester.platformDispatcher.defaultRouteNameTestValue = '/sign-in';
      addTearDown(tester.platformDispatcher.clearDefaultRouteNameTestValue);
      await tester.pumpWidget(
        TourismApp(
          catalogRepository: FakeTouristCatalogRepository(),
          locationRepository: FakeLocationRepository(),
          touristRepository: FakeTouristRepository(),
          contentRepository: FakeVillagerContentRepository(),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Continue with email'));
      await tester.pumpAndSettle();
      expect(find.text('Enter your email address.'), findsOneWidget);
      await enterEmail(tester, 'not-an-email');
      expect(find.text('Enter a valid email address.'), findsOneWidget);
      await enterEmail(tester, ' Traveller@Example.com ');
      expect(find.byType(TouristOtpScreen), findsOneWidget);
      expect(find.textContaining('traveller@example.com'), findsOneWidget);
      await tester.enterText(find.byKey(const Key('tourist-otp')), '000000');
      await tester.ensureVisible(find.text('Verify & continue'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Verify & continue'));
      await tester.pumpAndSettle();
      expect(find.text('Incorrect code. Please try again.'), findsOneWidget);
      expect(find.byType(ProfileScreen), findsNothing);
      await verifyEmail(tester);
      expect(find.byType(TouristOtpScreen), findsNothing);
      expect(find.byType(ProfileScreen), findsOneWidget);
      expect(find.text('traveller@example.com'), findsOneWidget);
      expect(find.text('Not added (optional)'), findsOneWidget);
      expect(find.text('Tourist'), findsOneWidget);
      expect(find.text('Enterprise account'), findsNothing);
      expect(find.text('Sign in with email'), findsNothing);
      expect(
        find.text('Sign in or register using your mobile number.'),
        findsNothing,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('Change email returns to the form and uses the updated email', (
    tester,
  ) async {
    tester.platformDispatcher.defaultRouteNameTestValue = '/sign-in';
    addTearDown(tester.platformDispatcher.clearDefaultRouteNameTestValue);
    await tester.pumpWidget(
      TourismApp(
        catalogRepository: FakeTouristCatalogRepository(),
        locationRepository: FakeLocationRepository(),
        touristRepository: FakeTouristRepository(),
        contentRepository: FakeVillagerContentRepository(),
      ),
    );
    await tester.pumpAndSettle();
    await enterEmail(tester);
    final resend = tester.widget<TextButton>(
      find.widgetWithText(TextButton, 'Resend in 30s'),
    );
    expect(resend.onPressed, isNull);
    await tester.tap(find.text('Change email'));
    await tester.pumpAndSettle();
    expect(find.byType(TouristSignInScreen), findsOneWidget);
    await enterEmail(tester, 'second@example.com');
    expect(find.textContaining('second@example.com'), findsOneWidget);
    await verifyEmail(tester);
    expect(find.text('second@example.com'), findsOneWidget);
  });

  testWidgets(
    'profile editing keeps email locked, accepts optional phone and signs out',
    (tester) async {
      tester.platformDispatcher.defaultRouteNameTestValue = '/sign-in';
      addTearDown(tester.platformDispatcher.clearDefaultRouteNameTestValue);
      await tester.pumpWidget(
        TourismApp(
          catalogRepository: FakeTouristCatalogRepository(),
          locationRepository: FakeLocationRepository(),
          touristRepository: FakeTouristRepository(),
          contentRepository: FakeVillagerContentRepository(),
        ),
      );
      await tester.pumpAndSettle();
      await enterEmail(tester);
      await verifyEmail(tester);
      await tester.tap(find.text('Edit profile'));
      await tester.pumpAndSettle();
      expect(find.byType(EditProfileScreen), findsOneWidget);
      expect(
        tester
            .widget<TextField>(
              find.descendant(
                of: find.byKey(const Key('profile-email')),
                matching: find.byType(TextField),
              ),
            )
            .readOnly,
        isTrue,
      );
      await tester.enterText(find.byKey(const Key('profile-name')), 'Arun');
      await tester.enterText(find.byKey(const Key('profile-phone')), 'invalid');
      await tester.ensureVisible(find.text('Save profile'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save profile'));
      await tester.pumpAndSettle();
      expect(
        find.text('Enter a valid phone number with 7–15 digits.'),
        findsOneWidget,
      );
      await tester.enterText(find.byKey(const Key('profile-phone')), '');
      await tester.ensureVisible(find.byKey(const Key('profile-address')));
      await tester.enterText(
        find.byKey(const Key('profile-address')),
        'Kolkata',
      );
      await tester.ensureVisible(find.text('Save profile'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save profile'));
      await tester.pumpAndSettle();
      expect(find.text('Arun'), findsOneWidget);
      expect(find.text('Kolkata'), findsOneWidget);
      expect(find.text('Not added (optional)'), findsOneWidget);
      await tester.tap(find.text('Sign out'));
      await tester.pumpAndSettle();
      expect(find.text('Welcome, traveller'), findsOneWidget);
      expect(find.text('Enterprise account'), findsOneWidget);
      expect(find.text('traveller@example.com'), findsNothing);
      final session = tester
          .element(find.byType(ProfileScreen))
          .read<TouristSessionProvider>();
      expect(session.profile, isNull);
    },
  );

  testWidgets(
    'sign-in preserves Explore filters and securely restores the tourist after app restart',
    (tester) async {
      final repository = FakeTouristRepository();
      await tester.pumpWidget(
        TourismApp(
          catalogRepository: FakeTouristCatalogRepository(),
          locationRepository: FakeLocationRepository(),
          touristRepository: repository,
          contentRepository: FakeVillagerContentRepository(),
        ),
      );
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'applique');
      await tester.tap(find.text('Profile'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Sign in with email'));
      await tester.pumpAndSettle();
      await enterEmail(tester);
      await verifyEmail(tester);
      await tester.tap(find.text('Home'));
      await tester.pumpAndSettle();
      expect(
        tester.widget<TextField>(find.byType(TextField)).controller!.text,
        'applique',
      );
      await tester.pumpWidget(
        TourismApp(
          catalogRepository: FakeTouristCatalogRepository(),
          locationRepository: FakeLocationRepository(),
          touristRepository: repository,
          contentRepository: FakeVillagerContentRepository(),
          key: ValueKey('restart'),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Profile'));
      await tester.pumpAndSettle();
      expect(find.text('traveller@example.com'), findsOneWidget);
      expect(find.text('Welcome, traveller'), findsNothing);
    },
  );

  for (final route in ['/verify-email', '/profile/edit']) {
    testWidgets('guest direct link $route returns to email entry', (
      tester,
    ) async {
      tester.platformDispatcher.defaultRouteNameTestValue = route;
      addTearDown(tester.platformDispatcher.clearDefaultRouteNameTestValue);
      await tester.pumpWidget(
        TourismApp(
          catalogRepository: FakeTouristCatalogRepository(),
          locationRepository: FakeLocationRepository(),
          touristRepository: FakeTouristRepository(),
          contentRepository: FakeVillagerContentRepository(),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(TouristSignInScreen), findsOneWidget);
      expect(find.byType(TouristOtpScreen), findsNothing);
      expect(find.byType(EditProfileScreen), findsNothing);
      await tester.tap(find.byTooltip('Back'));
      await tester.pumpAndSettle();
      expect(find.text('Welcome, traveller'), findsOneWidget);
    });
  }

  testWidgets('already signed-in tourists do not reopen the OTP flow', (
    tester,
  ) async {
    tester.platformDispatcher.defaultRouteNameTestValue = '/sign-in';
    addTearDown(tester.platformDispatcher.clearDefaultRouteNameTestValue);
    await tester.pumpWidget(
      TourismApp(
        catalogRepository: FakeTouristCatalogRepository(),
        locationRepository: FakeLocationRepository(),
        touristRepository: FakeTouristRepository(),
        contentRepository: FakeVillagerContentRepository(),
      ),
    );
    await tester.pumpAndSettle();
    await enterEmail(tester);
    await verifyEmail(tester);
    final router =
        tester.widget<MaterialApp>(find.byType(MaterialApp)).routerConfig!
            as GoRouter;
    router.go('/verify-email');
    await tester.pumpAndSettle();
    expect(find.byType(ProfileScreen), findsOneWidget);
    expect(find.byType(TouristOtpScreen), findsNothing);
  });
}

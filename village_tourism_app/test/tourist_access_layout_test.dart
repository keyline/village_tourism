import 'helpers/fake_location_repository.dart';
import 'helpers/fake_tourist_catalog_repository.dart';
import 'helpers/fake_tourist_repository.dart';
import 'helpers/fake_villager_content_repository.dart';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:setu/app.dart';
import 'package:setu/screens/tourist_otp/tourist_otp_screen.dart';
import 'package:setu/theme/app_theme.dart';
import 'package:setu/providers/tourist_session_provider.dart';

import 'helpers/tourist_access_helpers.dart';

void main() async {
  testWidgets(
    'expired code can be resent and clears the previous input and error',
    (tester) async {
      var now = DateTime(2026, 12, 3, 10);
      final session = testTouristProvider(now: () => now);
      addTearDown(session.dispose);
      await session.requestCode('traveller@example.com');
      await tester.pumpWidget(
        ChangeNotifierProvider.value(
          value: session,
          child: MaterialApp(
            theme: AppTheme.light,
            home: const TouristOtpScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('tourist-otp')), '000000');
      await tester.ensureVisible(find.text('Verify & continue'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Verify & continue'));
      await tester.pumpAndSettle();
      expect(find.text('Incorrect code. Please try again.'), findsOneWidget);
      now = now.add(TouristSessionProvider.codeLifetime);
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();
      expect(
        find.text('Code expired. Request another code to continue.'),
        findsOneWidget,
      );
      expect(
        tester
            .widget<FilledButton>(
              find.widgetWithText(FilledButton, 'Verify & continue'),
            )
            .onPressed,
        isNull,
      );
      await tester.ensureVisible(find.text('Resend code'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Resend code'));
      await tester.pumpAndSettle();
      expect(session.codeExpired, isFalse);
      expect(find.text('Incorrect code. Please try again.'), findsNothing);
      final field = find.descendant(
        of: find.byKey(const Key('tourist-otp')),
        matching: find.byType(TextField),
      );
      expect(tester.widget<TextField>(field).controller!.text, isEmpty);
      expect(find.text('Resend in 30s'), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  for (final size in [
    const Size(320, 700),
    const Size(390, 844),
    const Size(640, 360),
    const Size(1024, 768),
  ]) {
    testWidgets('tourist access fits $size with enlarged text and keyboard', (
      tester,
    ) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      tester.platformDispatcher.defaultRouteNameTestValue = '/sign-in';
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetViewInsets);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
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
      tester.view.viewInsets = FakeViewPadding(
        bottom: size.height < 500 ? 160 : 280,
      );
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byKey(const Key('tourist-email')));
      await tester.pumpAndSettle();
      await enterEmail(tester);
      tester.view.resetViewInsets();
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.ensureVisible(find.byKey(const Key('tourist-otp')));
      await tester.pumpAndSettle();
      tester.view.viewInsets = FakeViewPadding(
        bottom: size.height < 500 ? 160 : 280,
      );
      await tester.pumpAndSettle();
      await verifyEmail(tester);
      tester.view.resetViewInsets();
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.ensureVisible(find.text('Edit profile'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Edit profile'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byKey(const Key('profile-name')));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('profile-name')), 'Arun');
      await tester.ensureVisible(find.byKey(const Key('profile-phone')));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('profile-phone')),
        '+91 98765 43210',
      );
      await tester.ensureVisible(find.text('Save profile'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save profile'));
      await tester.pumpAndSettle();
      expect(find.text('Arun'), findsOneWidget);
      expect(find.text('+91 98765 43210'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}

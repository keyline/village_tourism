import 'helpers/fake_villager_repository.dart';
import 'helpers/fake_location_repository.dart';

import 'package:setu/providers/village_directory_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:setu/data/demo_locations.dart';
import 'package:setu/providers/location_provider.dart';
import 'package:setu/models/villager_application.dart';
import 'package:setu/models/villager_registration.dart';
import 'package:setu/navigator/app_routes.dart';
import 'package:setu/navigator/villager_routes.dart';
import 'package:setu/screens/villager_phone_otp/villager_phone_otp_screen.dart';
import 'package:setu/theme/app_theme.dart';

import 'helpers/tourist_action_helpers.dart';
import 'helpers/villager_onboarding_helpers.dart';

const registration = VillagerRegistration(
  name: 'Sita',
  phone: '9876543210',
  address: 'Artisans Lane, near the village school',
  village: pipiliVillage,
);

void main() async {
  for (final reason in ['', 'Please clarify your address.']) {
    testWidgets('rejected account resubmits with optional reason "$reason"', (
      tester,
    ) async {
      final directory = VillageDirectoryProvider(FakeLocationRepository());
      addTearDown(directory.dispose);
      final provider = testVillagerProvider(
        availableVillages: () => directory.villages,
        initialApplications: [
          VillagerApplication(
            registration: registration,
            submittedAt: DateTime(2026, 12, 1),
            status: VillagerApprovalStatus.rejected,
            rejectionReason: reason,
          ),
        ],
      );
      await provider.requestCode(registration.phone);
      await provider.verifyCode('123456');
      final router = GoRouter(
        initialLocation: AppRoutes.villagerApprovalPath,
        routes: villagerRoutes(),
      );
      addTearDown(provider.dispose);
      addTearDown(router.dispose);
      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider.value(value: provider),
            ChangeNotifierProvider.value(value: directory),
            ChangeNotifierProvider(create: (_) => LocationProvider()),
          ],
          child: MaterialApp.router(
            theme: AppTheme.light,
            routerConfig: router,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        find.text(
          reason.isEmpty
              ? 'Please review your registration details before submitting again.'
              : reason,
        ),
        findsOneWidget,
      );
      await tapVisible(tester, find.text('Edit and resubmit'));
      expect(find.text('Sita'), findsOneWidget);
      expect(find.text('Pipili'), findsOneWidget);
      await enterRequestField(
        tester,
        'villager-address',
        'Updated address beside the Pipili village school',
      );
      await tapVisible(tester, find.text('Resubmit for review'));
      expect(provider.application!.status, VillagerApprovalStatus.pending);
      expect(find.text('Pending review'), findsOneWidget);
      expect(
        find.text('Updated address beside the Pipili village school'),
        findsOneWidget,
      );
      expect(find.text('Edit and resubmit'), findsNothing);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }

  testWidgets(
    'expired OTP disables continuation and resending clears incorrect input',
    (tester) async {
      var now = DateTime(2026, 12, 3, 10);
      final provider = testVillagerProvider(now: () => now);
      addTearDown(provider.dispose);
      await provider.requestCode(registration.phone);
      await tester.pumpWidget(
        ChangeNotifierProvider.value(
          value: provider,
          child: MaterialApp(
            theme: AppTheme.light,
            home: const VillagerPhoneOtpScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await submitVillagerCode(tester, '000000');
      expect(find.text('Incorrect code. Please try again.'), findsOneWidget);
      now = now.add(const Duration(minutes: 5));
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<FilledButton>(
              find.widgetWithText(FilledButton, 'Verify & continue'),
            )
            .onPressed,
        isNull,
      );
      expect(
        find.text('Code expired. Request another code to continue.'),
        findsOneWidget,
      );
      await tapVisible(tester, find.text('Resend code'));
      final field = find.descendant(
        of: find.byKey(const Key('villager-otp')),
        matching: find.byType(TextField),
      );
      expect(tester.widget<TextField>(field).controller!.text, isEmpty);
      expect(find.text('Incorrect code. Please try again.'), findsNothing);
      expect(find.text('Resend in 30s'), findsOneWidget);
      expect(provider.application, isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );
}

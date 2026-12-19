import 'helpers/fake_tourist_catalog_repository.dart';
import 'helpers/fake_tourist_repository.dart';
import 'helpers/fake_villager_content_repository.dart';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:setu/app.dart';
import 'package:setu/theme/app_theme.dart';
import 'package:setu/navigator/app_routes.dart';
import 'package:setu/models/villager_application.dart';
import 'package:setu/models/villager_registration.dart';
import 'package:setu/providers/villager_workspace_provider.dart';
import 'package:setu/screens/villager_workspace/villager_dashboard_screen.dart';

import 'helpers/fake_villager_repository.dart';
import 'helpers/fake_location_repository.dart';
import 'helpers/fake_listing_repository.dart';
import 'helpers/tourist_action_helpers.dart';
import 'helpers/villager_onboarding_helpers.dart';

void main() {
  testWidgets(
    'approved villager without a village can start a new content listing and legacy routes remain safe',
    (tester) async {
      tester.platformDispatcher.defaultRouteNameTestValue = '/villager/sign-in';
      addTearDown(tester.platformDispatcher.clearDefaultRouteNameTestValue);
      final application = VillagerApplication(
        registration: const VillagerRegistration(
          firstName: 'Sita',
          phone: '9876543210',
          email: 'sita@example.test',
        ),
        submittedAt: DateTime(2026, 12, 7),
        status: VillagerApprovalStatus.approved,
      );
      await tester.pumpWidget(
        TourismApp(
          catalogRepository: FakeTouristCatalogRepository(),
          touristRepository: FakeTouristRepository(),
          contentRepository: FakeVillagerContentRepository(),
          villagerRepository: FakeVillagerRepository(
            applications: [application],
          ),
          listingRepository: FakeListingRepository(),
          locationRepository: FakeLocationRepository(),
        ),
      );
      await tester.pumpAndSettle();
      await signInVillager(tester);
      final context = tester.element(find.byType(VillagerDashboardScreen));
      expect(context.read<VillagerWorkspaceProvider>().canManage, isTrue);
      expect(Theme.of(context).colorScheme.primary, JharkhandColors.primary);
      expect(
        Theme.of(context).filledButtonTheme.style!.backgroundColor!.resolve({}),
        JharkhandColors.primary,
      );
      expect(
        context.read<VillagerWorkspaceProvider>().canCreateListings,
        isFalse,
      );
      expect(find.textContaining('Location not added'), findsOneWidget);
      expect(
        tester
            .widget<FilledButton>(
              find.widgetWithText(FilledButton, 'Create listing'),
            )
            .onPressed,
        isNotNull,
      );
      await tapVisible(tester, find.text('Create listing'));
      expect(find.text('Tours'), findsOneWidget);
      expect(find.text('Attractions'), findsOneWidget);
      GoRouter.of(context).go(AppRoutes.villagerCreateListingPath);
      await tester.pumpAndSettle();
      expect(
        find.textContaining('Contact the SETU team to assign a village'),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
      GoRouter.of(
        tester.element(
          find.textContaining('Contact the SETU team to assign a village'),
        ),
      ).go('/profile');
      await tester.pumpAndSettle();
      expect(find.textContaining('Sita'), findsOneWidget);
      await tapVisible(tester, find.text('Sign out'));
      expect(find.text('Welcome, traveller'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}

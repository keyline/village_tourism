import 'helpers/fake_tourist_catalog_repository.dart';
import 'helpers/fake_tourist_repository.dart';
import 'helpers/fake_villager_content_repository.dart';
import 'helpers/fake_listing_repository.dart';
import 'helpers/fake_villager_repository.dart';
import 'helpers/fake_location_repository.dart';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:setu/app.dart';
import 'package:setu/screens/villager_approval/villager_approval_screen.dart';
import 'package:setu/screens/villager_sign_in/villager_sign_in_screen.dart';

import 'helpers/tourist_action_helpers.dart';
import 'helpers/villager_onboarding_helpers.dart';

void main() {
  for (final size in [
    const Size(320, 700),
    const Size(390, 844),
    const Size(640, 360),
    const Size(1024, 768),
  ]) {
    testWidgets(
      'phone-first access and switching fit $size with double text and keyboard',
      (tester) async {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1;
        tester.platformDispatcher.textScaleFactorTestValue = 2;
        tester.platformDispatcher.defaultRouteNameTestValue = '/account-role';
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        addTearDown(tester.view.resetViewInsets);
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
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
        await tapVisible(tester, find.text('Continue as an enterprise'));
        tester.view.viewInsets = FakeViewPadding(
          bottom: size.height < 500 ? 160 : 280,
        );
        await tester.pumpAndSettle();
        await requestVillagerCode(tester);
        await submitVillagerCode(tester);
        await fillVillagerDetails(tester);
        tester.view.resetViewInsets();
        await tester.pumpAndSettle();
        await selectVillagerVillage(tester);
        await tapVisible(tester, find.byKey(const Key('villager-continue')));
        expect(find.byType(VillagerApprovalScreen), findsOneWidget);
        expect(tester.takeException(), isNull);
        await tapVisible(tester, find.text('Back to Profile'));
        await tapVisible(tester, find.text('Sign out'));
        await tapVisible(tester, find.text('Enterprise account'));
        await tapVisible(tester, find.text('Continue as an enterprise'));
        expect(find.byType(VillagerSignInScreen), findsOneWidget);
        await signInVillager(tester, '9000000002');
        expect(find.text('Changes required'), findsOneWidget);
        expect(tester.takeException(), isNull);
        await tapVisible(tester, find.text('Edit and resubmit'));
        expect(find.text('Manoj'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  }
}

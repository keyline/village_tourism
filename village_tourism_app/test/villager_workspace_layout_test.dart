import 'package:setu/data/demo_villager_workspace.dart';

import 'helpers/fake_location_repository.dart';
import 'helpers/fake_tourist_catalog_repository.dart';
import 'helpers/fake_tourist_repository.dart';
import 'helpers/fake_villager_content_repository.dart';
import 'helpers/fake_listing_repository.dart';
import 'helpers/fake_villager_repository.dart';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:setu/app.dart';
import 'package:setu/widgets/app_dropdown_field.dart';
import 'package:setu/screens/villager_workspace/villager_dashboard_screen.dart';
import 'package:setu/screens/explore/widgets/explore_brand_header.dart';
import 'package:setu/widgets/notifications_button.dart';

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
      'workspace, editor and received requests fit $size at double text size',
      (tester) async {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1;
        tester.platformDispatcher.textScaleFactorTestValue = 2;
        tester.platformDispatcher.defaultRouteNameTestValue =
            '/villager/sign-in';
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        addTearDown(tester.view.resetViewInsets);
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        addTearDown(tester.platformDispatcher.clearDefaultRouteNameTestValue);
        await tester.pumpWidget(
          TourismApp(
            initialActivities: demoHostRequests(),
            catalogRepository: FakeTouristCatalogRepository(),
            locationRepository: FakeLocationRepository(),
            touristRepository: FakeTouristRepository(),
            contentRepository: FakeVillagerContentRepository(),
            villagerRepository: FakeVillagerRepository(),
            listingRepository: FakeListingRepository(),
          ),
        );
        await tester.pumpAndSettle();
        await signInVillager(tester, '9000000003');
        expect(tester.takeException(), isNull);
        final header = find.byType(ExploreBrandHeader);
        final headerBounds = tester.getRect(header);
        expect(find.byType(NotificationsButton).hitTestable(), findsOneWidget);
        await tester.drag(find.byType(Scrollable).first, const Offset(0, -200));
        await tester.pumpAndSettle();
        expect(tester.getRect(header), headerBounds);
        final router = GoRouter.of(
          tester.element(find.byType(VillagerDashboardScreen)),
        );
        await tapVisible(tester, find.text('Listings'));
        expect(tester.getRect(header), headerBounds);
        expect(tester.takeException(), isNull);
        await openLegacyListingEditor(tester);
        final photoSection = tester.getRect(
          find.byKey(const Key('listing-photo-section')),
        );
        final priceUnit = tester.getRect(
          find.byKey(const ValueKey('listing-unit-product')),
        );
        final submitButton = tester.getRect(
          find.byKey(const Key('submit-listing')),
        );
        expect(photoSection.left, priceUnit.left);
        expect(photoSection.right, priceUnit.right);
        expect(submitButton.left, photoSection.left);
        expect(submitButton.right, photoSection.right);
        expect(
          tester.getTopLeft(find.text('Photos (0/4)')).dx,
          photoSection.left + 16,
        );
        expect(
          tester.getTopLeft(find.text('Use sample photos')).dx,
          photoSection.left + 16,
        );

        tester.view.viewInsets = FakeViewPadding(
          bottom: size.height < 500 ? 140 : 260,
        );
        await tester.pumpAndSettle();
        await enterRequestField(tester, 'listing-title', 'A village painting');
        await enterRequestField(
          tester,
          'listing-description',
          'Traditional painting made by our local village artists.',
        );
        await enterRequestField(tester, 'listing-price', '250');
        tester.view.resetViewInsets();
        await tester.pumpAndSettle();
        await tapVisible(tester, find.byType(AppDropdownField<String>).first);
        await tapVisible(tester, find.text('Event').last);
        await tapVisible(tester, find.byKey(const Key('listing-start')));
        expect(tester.takeException(), isNull);
        await tapVisible(tester, find.text('Cancel'));
        await tapVisible(tester, find.text('Use sample photos'));
        await tapVisible(tester, find.byKey(const ValueKey('photo-Craft')));
        expect(tester.takeException(), isNull);
        await tapVisible(tester, find.byTooltip('Back'));
        await tapVisible(tester, find.text('Discard'));
        await tapVisible(tester, find.text('Enquiries'));
        expect(tester.getRect(header), headerBounds);
        await tapVisible(
          tester,
          find.byKey(const ValueKey('received-HOST-ENQ-1')),
        );
        tester.view.viewInsets = FakeViewPadding(
          bottom: size.height < 500 ? 140 : 260,
        );
        await tester.pumpAndSettle();
        await enterRequestField(
          tester,
          'host-reply',
          'Please visit our workshop on Saturday morning.',
        );
        await tapVisible(tester, find.text('Send reply'));
        expect(find.text('Host reply'), findsOneWidget);
        expect(tester.takeException(), isNull);
        await tester.pump(const Duration(seconds: 5));
        await tester.pumpAndSettle();
        tester.view.resetViewInsets();
        router.go('/villager/workspace/enquiries');
        await tester.pumpAndSettle();
        await tapVisible(
          tester,
          find.byKey(const ValueKey('received-HOST-RSVP-1')),
        );
        expect(find.text('Event schedule'), findsNothing);
        expect(find.byKey(const Key('host-reply')), findsOneWidget);
        expect(find.text('Registration confirmed'), findsNothing);
        expect(tester.takeException(), isNull);
        router.go('/villager/workspace/listings/pattachitra');
        await tester.pumpAndSettle();
        await tapVisible(tester, find.text('Deactivate listing'));
        expect(tester.takeException(), isNull);
        await tapVisible(
          tester,
          find.widgetWithText(FilledButton, 'Deactivate listing'),
        );
        await tester.pump(const Duration(seconds: 5));
        await tester.pumpAndSettle();
        router.go('/villager/workspace/listings/pattachitra');
        await tester.pumpAndSettle();
        expect(find.text('Inactive'), findsOneWidget);
        await tapVisible(tester, find.text('Reactivate listing'));
        expect(find.text('Reactivate for review'), findsOneWidget);
        await tapVisible(tester, find.byKey(const Key('submit-listing')));
        expect(find.text('Pending review'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  }
}

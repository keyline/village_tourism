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
import 'package:provider/provider.dart';
import 'package:setu/app.dart';
import 'package:setu/providers/app_session_provider.dart';

import 'helpers/tourist_access_helpers.dart';

import 'package:setu/models/villager_listing.dart';
import 'package:setu/models/listing.dart';
import 'package:setu/widgets/app_dropdown_field.dart';
import 'package:setu/providers/villager_onboarding_provider.dart';
import 'package:setu/providers/villager_workspace_provider.dart';
import 'package:setu/screens/not_found/not_found_screen.dart';
import 'package:setu/screens/villager_approval/villager_approval_screen.dart';
import 'package:setu/screens/villager_sign_in/villager_sign_in_screen.dart';
import 'package:setu/screens/villager_workspace/villager_dashboard_screen.dart';

import 'helpers/tourist_action_helpers.dart';
import 'helpers/villager_onboarding_helpers.dart';

Future<void> openWorkspace(
  WidgetTester tester, {
  FakeListingRepository? listings,
}) async {
  tester.platformDispatcher.defaultRouteNameTestValue = '/villager/sign-in';
  addTearDown(tester.platformDispatcher.clearDefaultRouteNameTestValue);
  await tester.pumpWidget(
    TourismApp(
      initialActivities: demoHostRequests(),
      catalogRepository: FakeTouristCatalogRepository(),
      locationRepository: FakeLocationRepository(),
      touristRepository: FakeTouristRepository(),
      contentRepository: FakeVillagerContentRepository(),
      villagerRepository: FakeVillagerRepository(),
      listingRepository: listings ?? FakeListingRepository(),
    ),
  );
  await tester.pumpAndSettle();
  await signInVillager(tester, '9000000003');
}

void main() async {
  testWidgets(
    'only active master categories are offered and accommodation uses nightly pricing',
    (tester) async {
      final repository = FakeListingRepository(
        availableCategories: fakeListingCategories
            .where((item) => item.name != 'Product')
            .toList(),
      );
      await openWorkspace(tester, listings: repository);
      await openLegacyListingEditor(tester);
      await tapVisible(tester, find.byType(AppDropdownField<String>).first);
      expect(find.text('Product'), findsNothing);
      expect(find.text('Event'), findsOneWidget);
      expect(find.text('Service'), findsOneWidget);
      await tapVisible(tester, find.text('Accommodation').last);
      expect(
        find.byKey(const ValueKey('listing-unit-accommodation')),
        findsOneWidget,
      );
      expect(find.text('Night'), findsOneWidget);
      expect(find.byKey(const Key('listing-start')), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'editing keeps its category locked and category deactivation prevents resubmission',
    (tester) async {
      final repository = FakeListingRepository();
      await openWorkspace(tester, listings: repository);
      final context = tester.element(find.byType(VillagerDashboardScreen));
      final workspace = context.read<VillagerWorkspaceProvider>();
      GoRouter.of(context).go('/villager/workspace/listings/pattachitra/edit');
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<AppDropdownField<String>>(
              find.byType(AppDropdownField<String>).first,
            )
            .onChanged,
        isNull,
      );
      repository.availableCategories = fakeListingCategories
          .where((item) => item.name != 'Product')
          .toList();
      await workspace.refresh();
      await tester.pumpAndSettle();
      expect(
        find.textContaining('This listing category is inactive.'),
        findsOneWidget,
      );
      await tapVisible(tester, find.byKey(const Key('submit-listing')));
      expect(find.text('Select a category.'), findsOneWidget);
      expect(repository.lastSubmittedVersion, isNull);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'active listing category sets the type, price units and event fields',
    (tester) async {
      await openWorkspace(tester);
      await openLegacyListingEditor(tester);
      expect(find.text('Listing type'), findsNothing);
      await tapVisible(tester, find.byType(AppDropdownField<String>).first);
      await tapVisible(tester, find.text('Service').last);
      expect(
        find.byKey(const ValueKey('listing-unit-service')),
        findsOneWidget,
      );
      await tapVisible(tester, find.byType(AppDropdownField<String>).first);
      await tapVisible(tester, find.text('Event').last);
      await tapVisible(tester, find.byKey(const Key('submit-listing')));
      expect(find.text('Choose a future event date and time.'), findsOneWidget);
      expect(
        find.text('Use 5 to 160 characters for the event location.'),
        findsOneWidget,
      );
      await enterRequestField(
        tester,
        'listing-title',
        'Village music gathering',
      );
      await enterRequestField(
        tester,
        'listing-description',
        'Join our village musicians for an evening of traditional songs.',
      );
      await enterRequestField(tester, 'listing-price', '0');
      await enterRequestField(
        tester,
        'listing-venue',
        'The village community courtyard',
      );
      await tapVisible(tester, find.byKey(const Key('listing-start')));
      await tapVisible(tester, find.text('OK'));
      await tapVisible(tester, find.text('OK'));
      await tapVisible(tester, find.byKey(const Key('listing-end')));
      await tapVisible(tester, find.text('OK'));
      await tapVisible(tester, find.text('OK'));
      await tapVisible(tester, find.text('Use sample photos'));
      await tapVisible(tester, find.byKey(const ValueKey('photo-Performance')));
      await tapVisible(tester, find.byKey(const Key('submit-listing')));
      expect(
        find.text('The end must be after the event start.'),
        findsOneWidget,
      );
      await tapVisible(tester, find.text('Remove end time'));
      await tapVisible(tester, find.byKey(const Key('submit-listing')));
      expect(find.text('Pending review'), findsOneWidget);
      expect(find.text('Event schedule'), findsOneWidget);
      final saved = tester
          .element(find.text('My listing'))
          .read<VillagerWorkspaceProvider>()
          .listings
          .first
          .listing;
      expect(saved.type, ListingType.event);
      expect(saved.category, 'Event');
      expect(
        saved.categoryId,
        fakeListingCategories.firstWhere((item) => item.name == 'Event').id,
      );
      expect(saved.priceUnit, 'person');
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets(
    'approved account opens dashboard and profile returns to its workspace',
    (tester) async {
      await openWorkspace(tester);
      expect(find.text('Hello, Bina'), findsOneWidget);
      expect(find.text('New enquiries'), findsOneWidget);
      await tapVisible(tester, find.byTooltip('Profile'));
      expect(find.text('My workspace'), findsOneWidget);
      expect(find.text('Enterprise account'), findsNothing);
      expect(find.text('Sign in with email'), findsNothing);
      await tapVisible(tester, find.text('My workspace'));
      expect(find.byType(VillagerDashboardScreen), findsOneWidget);
      final router = GoRouter.of(
        tester.element(find.byType(VillagerDashboardScreen)),
      );
      for (final path in [
        '/villager/sign-in',
        '/villager/register',
        '/villager/approval',
        '/villager/verify-phone',
      ]) {
        router.go(path);
        await tester.pumpAndSettle();
        expect(find.byType(VillagerDashboardScreen), findsOneWidget);
      }
      await tapVisible(tester, find.byTooltip('Profile'));
      expect(find.text('Switch enterprise account'), findsNothing);
      await tapVisible(tester, find.text('Sign out'));
      expect(find.text('Welcome, traveller'), findsOneWidget);
      expect(find.textContaining('9000000003'), findsNothing);
      router.go('/villager/workspace');
      await tester.pumpAndSettle();
      expect(find.byType(VillagerSignInScreen), findsOneWidget);
    },
  );

  testWidgets(
    'product form validates, submits pending, and warns before discarding',
    (tester) async {
      await openWorkspace(tester);
      await openLegacyListingEditor(tester);
      await tapVisible(tester, find.byKey(const Key('submit-listing')));
      expect(find.text('Select a category.'), findsOneWidget);
      expect(find.text('Select at least one photo.'), findsOneWidget);
      await enterRequestField(
        tester,
        'listing-title',
        'A hand-painted village gift',
      );
      await enterRequestField(
        tester,
        'listing-description',
        'A small painting made by our village artists using traditional colours.',
      );
      await enterRequestField(tester, 'listing-price', '450');
      await tapVisible(tester, find.byType(AppDropdownField<String>).first);
      await tapVisible(tester, find.text('Product').last);
      await tapVisible(tester, find.text('Use sample photos'));
      await tapVisible(tester, find.byKey(const ValueKey('photo-Craft')));
      await tapVisible(tester, find.byKey(const Key('submit-listing')));
      expect(find.text('A hand-painted village gift'), findsOneWidget);
      expect(find.text('Pending review'), findsOneWidget);
      final context = tester.element(find.text('My listing'));
      final provider = context.read<VillagerWorkspaceProvider>();
      expect(provider.listings.first.status, ListingApprovalStatus.pending);
      expect(
        provider.publicListings.any(
          (item) => item.title == 'A hand-painted village gift',
        ),
        isFalse,
      );
      GoRouter.of(context).go('/villager/workspace/listings/new');
      await tester.pumpAndSettle();
      await enterRequestField(tester, 'listing-title', 'Unsaved title');
      await tapVisible(tester, find.byTooltip('Back'));
      expect(find.text('Discard changes?'), findsOneWidget);
      await tapVisible(tester, find.text('Keep editing'));
      expect(find.text('Unsaved title'), findsOneWidget);
      await tapVisible(tester, find.byTooltip('Back'));
      await tapVisible(tester, find.text('Discard'));
      expect(find.text('Unsaved title'), findsNothing);
      expect(provider.listings, hasLength(5));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'rejected listing shows feedback, resubmits and deactivates with confirmation',
    (tester) async {
      await openWorkspace(tester);
      await tapVisible(tester, find.text('Listings'));
      await tapVisible(tester, find.text('A village stay with our family'));
      expect(find.textContaining('bathroom facilities'), findsOneWidget);
      await tapVisible(tester, find.text('Edit and resubmit'));
      await enterRequestField(
        tester,
        'listing-description',
        'One room with an attached bathroom. Breakfast and dinner are included in the nightly price.',
      );
      await tapVisible(tester, find.byKey(const Key('submit-listing')));
      expect(find.text('Pending review'), findsOneWidget);
      expect(find.textContaining('Review feedback:'), findsNothing);
      await tapVisible(tester, find.text('Deactivate listing'));
      await tapVisible(tester, find.text('Cancel'));
      expect(find.text('Pending review'), findsOneWidget);
      await tapVisible(tester, find.text('Deactivate listing'));
      await tapVisible(
        tester,
        find.widgetWithText(FilledButton, 'Deactivate listing'),
      );
      await tapVisible(tester, find.text('Inactive').first);
      expect(find.text('A village stay with our family'), findsOneWidget);
      await tapVisible(tester, find.text('A village stay with our family'));
      expect(find.text('Edit listing'), findsNothing);
      expect(find.text('Deactivate listing'), findsNothing);
      expect(find.text('Reactivate listing'), findsOneWidget);
      await tapVisible(tester, find.text('Reactivate listing'));
      expect(find.text('Reactivate for review'), findsOneWidget);
      expect(
        find.text(
          'One room with an attached bathroom. Breakfast and dinner are included in the nightly price.',
        ),
        findsOneWidget,
      );
      await enterRequestField(tester, 'listing-price', '1450');
      await tapVisible(tester, find.byKey(const Key('submit-listing')));
      expect(find.text('Pending review'), findsOneWidget);
      expect(find.text('Reactivate listing'), findsNothing);
      final workspace = tester
          .element(find.text('My listing'))
          .read<VillagerWorkspaceProvider>();
      final restored = workspace.listingById('host-family-stay')!;
      expect(restored.listing.price, 1450);
      expect(restored.status, ListingApprovalStatus.pending);
      expect(workspace.listings, hasLength(4));
      expect(
        workspace.publicListings.any((item) => item.id == 'host-family-stay'),
        isFalse,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'reactivation keeps the revision opened with when listings refresh during editing',
    (tester) async {
      final repository = FakeListingRepository();
      await openWorkspace(tester, listings: repository);
      final context = tester.element(find.byType(VillagerDashboardScreen));
      final workspace = context.read<VillagerWorkspaceProvider>();
      await workspace.deactivate('pattachitra');
      GoRouter.of(context).go('/villager/workspace/listings/pattachitra/edit');
      await tester.pumpAndSettle();
      final original = repository.items.firstWhere(
        (item) => item.listing.id == 'pattachitra',
      );
      repository.items.remove(original);
      repository.items.add(
        VillagerListing(
          ownerPhone: original.ownerPhone,
          listing: original.listing,
          status: original.status,
          updatedAt: original.updatedAt,
          submissionVersion: original.submissionVersion + 1,
        ),
      );
      await workspace.refresh();
      await tester.pumpAndSettle();
      await tapVisible(tester, find.byKey(const Key('submit-listing')));
      expect(repository.lastSubmittedVersion, original.submissionVersion);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'host reply appears on the tourist activity and cannot start a chat',
    (tester) async {
      await openWorkspace(tester);
      await tapVisible(tester, find.text('Enquiries'));
      await tapVisible(
        tester,
        find.byKey(const ValueKey('received-HOST-ENQ-1')),
      );
      expect(find.text('Ananya'), findsOneWidget);
      expect(find.text('Phone number not provided'), findsOneWidget);
      await tapVisible(tester, find.text('Send reply'));
      expect(find.text('Enter your reply.'), findsOneWidget);
      await enterRequestField(
        tester,
        'host-reply',
        'Please visit our workshop on Saturday morning.',
      );
      await tapVisible(tester, find.text('Send reply'));
      expect(find.text('Host reply'), findsOneWidget);
      expect(find.text('Send reply'), findsNothing);
      final context = tester.element(find.text('Host reply'));
      final router = GoRouter.of(context);
      context.read<AppSessionProvider>().signOut();
      await tester.pump(const Duration(seconds: 5));
      router.go('/sign-in');
      await tester.pumpAndSettle();
      await enterEmail(tester, 'visitor@example.com');
      await verifyEmail(tester);
      router.go('/activity/HOST-ENQ-1');
      await tester.pumpAndSettle();
      expect(find.text('Replied'), findsOneWidget);
      expect(
        find.text('Please visit our workshop on Saturday morning.'),
        findsOneWidget,
      );
      expect(find.byKey(const Key('host-reply')), findsNothing);
    },
  );

  testWidgets('event enquiries show contact details and allow a host reply', (
    tester,
  ) async {
    await openWorkspace(tester);
    await tapVisible(tester, find.text('Enquiries'));
    await tapVisible(
      tester,
      find.byKey(const ValueKey('received-HOST-RSVP-1')),
    );
    expect(find.text('Arun'), findsOneWidget);
    expect(find.text('arun@example.com'), findsOneWidget);
    expect(find.text('Registration confirmed'), findsNothing);
    expect(find.text('Enquiry'), findsWidgets);
    expect(find.text('Send reply'), findsOneWidget);
  });

  testWidgets('workspace routes require verification and profile approval', (
    tester,
  ) async {
    tester.platformDispatcher.defaultRouteNameTestValue = '/villager/workspace';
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
    final context = tester.element(find.byType(VillagerSignInScreen));
    final router = GoRouter.of(context);
    final session = context.read<VillagerOnboardingProvider>();
    for (final phone in [null, '9000000001', '9000000002']) {
      if (phone != null) {
        await session.requestCode(phone);
        await session.verifyCode('123456');
      }
      for (final path in [
        '/villager/workspace',
        '/villager/workspace/listings',
        '/villager/workspace/enquiries',
        '/villager/workspace/listings/new',
        '/villager/workspace/listings/pattachitra',
        '/villager/workspace/listings/pattachitra/edit',
        '/villager/workspace/requests/HOST-ENQ-1',
      ]) {
        router.go(path);
        await tester.pumpAndSettle();
        expect(
          find.byType(
            phone == null ? VillagerSignInScreen : VillagerApprovalScreen,
          ),
          findsOneWidget,
        );
        expect(find.text('Hello, Bina'), findsNothing);
        expect(find.text('Ananya'), findsNothing);
      }
      session.signOut();
    }
  });

  testWidgets(
    'pending edits disappear from Explore, search and public detail routes',
    (tester) async {
      await openWorkspace(tester);
      final context = tester.element(find.byType(VillagerDashboardScreen));
      final router = GoRouter.of(context);
      router.go('/villager/workspace/listings/pattachitra/edit');
      await tester.pumpAndSettle();
      await enterRequestField(
        tester,
        'listing-title',
        'Private revised painting',
      );
      await tapVisible(tester, find.byKey(const Key('submit-listing')));
      expect(find.text('Pending review'), findsOneWidget);
      router.go('/villager/workspace/listings/foreign');
      await tester.pumpAndSettle();
      expect(find.byType(NotFoundScreen), findsOneWidget);
      expect(find.text('Explore villages'), findsNothing);
      tester
          .element(find.byType(NotFoundScreen))
          .read<AppSessionProvider>()
          .signOut();
      router.go('/listings/pattachitra');
      await tester.pumpAndSettle();
      expect(find.byType(NotFoundScreen), findsOneWidget);
      router.go('/search?q=painting');
      await tester.pumpAndSettle();
      expect(find.text('Private revised painting'), findsNothing);
    },
  );
}

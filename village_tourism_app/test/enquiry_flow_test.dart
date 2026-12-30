import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:setu/app.dart';
import 'package:setu/models/enquiry.dart';
import 'package:setu/models/tourist_listing.dart';
import 'package:setu/providers/app_session_provider.dart';
import 'package:setu/screens/enquiries/enquiry_create_screen.dart';
import 'package:setu/screens/enquiries/enquiry_details_screen.dart';
import 'package:setu/screens/tourist_sign_in/tourist_sign_in_screen.dart';
import 'package:setu/widgets/enquiry_card.dart';

import 'helpers/fake_enquiry_repository.dart';
import 'helpers/fake_location_repository.dart';
import 'helpers/fake_tourist_catalog_repository.dart';
import 'helpers/fake_tourist_repository.dart';
import 'helpers/fake_villager_content_repository.dart';
import 'helpers/fake_villager_repository.dart';
import 'helpers/fake_listing_repository.dart';
import 'helpers/tourist_access_helpers.dart';
import 'helpers/tourist_action_helpers.dart';
import 'helpers/villager_onboarding_helpers.dart';

Future<({FakeEnquiryRepository enquiries, FakeTouristRepository tourists})>
pumpEnquiries(
  WidgetTester tester, {
  bool host = false,
  TouristListing listing = enquiryListing,
}) async {
  final tourists = FakeTouristRepository();
  final enquiries = FakeEnquiryRepository(
    identity: (token) => tourists.tokens[token] ?? token,
  );
  tester.platformDispatcher.defaultRouteNameTestValue = host
      ? '/villager/sign-in'
      : '/discover/${listing.module}/${listing.id}';
  addTearDown(tester.platformDispatcher.clearDefaultRouteNameTestValue);
  await tester.pumpWidget(
    TourismApp(
      catalogRepository: FakeTouristCatalogRepository(listings: [listing]),
      touristRepository: tourists,
      enquiryRepository: enquiries,
      locationRepository: FakeLocationRepository(),
      contentRepository: FakeVillagerContentRepository(),
      villagerRepository: FakeVillagerRepository(),
      listingRepository: FakeListingRepository(),
    ),
  );
  await tester.pumpAndSettle();
  return (enquiries: enquiries, tourists: tourists);
}

Future<void> openForm(WidgetTester tester) async {
  await tapVisible(tester, find.byKey(const Key('enquire-button')));
  expect(find.byType(TouristSignInScreen), findsOneWidget);
  await enterEmail(tester);
  await verifyEmail(tester);
  expect(find.byType(EnquiryCreateScreen), findsOneWidget);
}

void main() {
  for (final available in [true, false]) {
    testWidgets(
      available
          ? 'renamed enquiry titles appear in My Activity with original names in details'
          : 'unavailable listings retain readable enquiry cards and details',
      (tester) async {
        final fixtures = await pumpEnquiries(tester);
        await openForm(tester);
        fixtures.enquiries.sender = () async {
          final enquiry = enquiryFixture(
            email: 'traveller@example.com',
            currentListingName: available ? 'Renamed village experience' : null,
            listingAvailable: available,
          );
          fixtures.enquiries.records.add(enquiry);
          return enquiry;
        };
        await enterRequestField(tester, 'request-name', 'Mira');
        await enterRequestField(
          tester,
          'enquiry-message',
          'Please share availability and details about the trail.',
        );
        await tapVisible(tester, find.byKey(const Key('submit-enquiry')));
        expect(find.byType(EnquiryDetailsScreen), findsOneWidget);
        if (available) {
          expect(find.text('Renamed village experience'), findsOneWidget);
          expect(find.text('Enquired as: Village craft trail'), findsOneWidget);
          expect(find.text('Listing unavailable'), findsNothing);
        } else {
          expect(find.text('Village craft trail'), findsOneWidget);
          expect(find.text('Listing unavailable'), findsOneWidget);
        }
        await tapVisible(tester, find.text('View My Activity'));
        final card = find.byType(EnquiryCard);
        expect(card, findsOneWidget);
        expect(
          find.descendant(
            of: card,
            matching: find.text(
              available ? 'Renamed village experience' : 'Village craft trail',
            ),
          ),
          findsOneWidget,
        );
        await tapVisible(tester, card);
        expect(find.byType(EnquiryDetailsScreen), findsOneWidget);
        expect(
          find.text(
            available
                ? 'Enquired as: Village craft trail'
                : 'Listing unavailable',
          ),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets('unassigned listing sends an enquiry to the SETU team', (
    tester,
  ) async {
    final fixtures = await pumpEnquiries(
      tester,
      listing: const TouristListing(
        id: 7,
        module: 'tours',
        name: 'Village craft trail',
        state: 'Odisha',
        district: 'Koraput',
        villages: ['Dasmantpur'],
        canEnquire: true,
        enquiryHandledBySetu: true,
      ),
    );
    await openForm(tester);
    expect(find.text('Ask the SETU team'), findsOneWidget);
    expect(
      find.textContaining('Your enquiry will be handled by the SETU team.'),
      findsOneWidget,
    );
    expect(find.text('Ask the host'), findsNothing);
    await enterRequestField(tester, 'request-name', 'Mira');
    await enterRequestField(
      tester,
      'enquiry-message',
      'Please help arrange my village visit.',
    );
    await tapVisible(tester, find.byKey(const Key('submit-enquiry')));
    expect(find.byType(EnquiryDetailsScreen), findsOneWidget);
    expect(
      find.text(
        'Your enquiry has been received. Find it anytime in My Activity.',
      ),
      findsOneWidget,
    );
    expect(fixtures.enquiries.records, hasLength(1));
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'guest sign-in returns to the correct listing and enquiry appears in My Activity',
    (tester) async {
      final fixtures = await pumpEnquiries(tester);
      await openForm(tester);
      await tapVisible(tester, find.byKey(const Key('submit-enquiry')));
      expect(
        find.text('Enter your name so the host knows who you are.'),
        findsOneWidget,
      );
      expect(fixtures.enquiries.records, isEmpty);
      await enterRequestField(tester, 'request-name', 'Mira');
      await enterRequestField(
        tester,
        'enquiry-message',
        'Please share availability and details about the trail.',
      );
      await tapVisible(tester, find.byKey(const Key('submit-enquiry')));
      expect(find.byType(EnquiryDetailsScreen), findsOneWidget);
      expect(find.text('Enquiry sent'), findsOneWidget);
      expect(find.text('Awaiting response'), findsOneWidget);
      expect(fixtures.enquiries.records.single.email, 'traveller@example.com');
      await tapVisible(tester, find.text('View My Activity'));
      expect(find.byType(EnquiryCard), findsOneWidget);
      expect(find.textContaining('Demo mode'), findsNothing);
      expect(find.text('Preview sample activity'), findsNothing);
      await tapVisible(tester, find.byType(EnquiryCard));
      expect(find.text('Your enquiry', skipOffstage: true), findsWidgets);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'failed send retains the form and reuses the same request key on retry',
    (tester) async {
      final fixtures = await pumpEnquiries(tester);
      fixtures.enquiries.failures = 1;
      await openForm(tester);
      await enterRequestField(tester, 'request-name', 'Mira');
      await enterRequestField(
        tester,
        'enquiry-message',
        'Please share details about the trail.',
      );
      await tapVisible(tester, find.byKey(const Key('submit-enquiry')));
      expect(find.textContaining('Could not connect'), findsOneWidget);
      expect(find.byType(EnquiryCreateScreen), findsOneWidget);
      expect(
        find.text('Please share details about the trail.'),
        findsOneWidget,
      );
      await tapVisible(tester, find.byKey(const Key('submit-enquiry')));
      expect(find.text('Enquiry sent'), findsOneWidget);
      expect(fixtures.enquiries.records, hasLength(1));
      expect(fixtures.enquiries.submittedKeys, hasLength(2));
      expect(
        fixtures.enquiries.submittedKeys.first,
        fixtures.enquiries.submittedKeys.last,
      );
      await tapVisible(tester, find.text('View My Activity'));
      expect(find.byType(EnquiryCard), findsOneWidget);
      expect(find.textContaining('Could not connect'), findsNothing);
    },
  );

  testWidgets('repeated taps send once while the server is responding', (
    tester,
  ) async {
    final fixtures = await pumpEnquiries(tester);
    final pending = Completer<Enquiry>();
    fixtures.enquiries.sender = () => pending.future;
    await openForm(tester);
    await enterRequestField(tester, 'request-name', 'Mira');
    await enterRequestField(
      tester,
      'enquiry-message',
      'Please share details about the trail.',
    );
    await tester.ensureVisible(find.byKey(const Key('submit-enquiry')));
    await tester.tap(find.byKey(const Key('submit-enquiry')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('submit-enquiry')));
    await tester.pump();
    expect(fixtures.enquiries.submittedKeys, hasLength(1));
    final record = enquiryFixture();
    fixtures.enquiries.records.add(record);
    pending.complete(record);
    await tester.pumpAndSettle();
    expect(find.text('Enquiry sent'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'host reply survives retry and appears in the tourist My Activity',
    (tester) async {
      final fixtures = await pumpEnquiries(tester, host: true);
      fixtures.enquiries.records.add(enquiryFixture());
      await signInVillager(tester, '9000000003');
      final router = GoRouter.of(tester.element(find.byType(Scaffold).first));
      router.go('/villager/workspace/enquiries');
      await tester.pumpAndSettle();
      expect(find.byType(EnquiryCard), findsOneWidget);
      expect(fixtures.enquiries.inboxRequests.last.host, isTrue);
      await tapVisible(tester, find.byType(EnquiryCard));
      expect(find.text('Traveller enquiry'), findsOneWidget);
      expect(find.text('traveller@example.com'), findsOneWidget);
      expect(find.text('Mira'), findsOneWidget);
      expect(find.textContaining('Demo mode'), findsNothing);
      await tapVisible(tester, find.text('Send reply'));
      expect(find.text('Enter your reply.'), findsOneWidget);
      expect(fixtures.enquiries.replyRequests, isEmpty);
      fixtures.enquiries.replyFailures = 1;
      await enterRequestField(
        tester,
        'host-reply',
        'Yes, we can arrange a village visit.',
      );
      await tapVisible(tester, find.text('Send reply'));
      expect(find.textContaining('Could not connect'), findsOneWidget);
      expect(find.text('Yes, we can arrange a village visit.'), findsOneWidget);
      await tapVisible(tester, find.text('Send reply'));
      expect(fixtures.enquiries.records.single.status, 'replied');
      expect(find.text('Replied'), findsOneWidget);
      expect(find.text('Reply'), findsOneWidget);
      expect(find.text('Replied by Village host'), findsOneWidget);
      expect(find.byKey(const Key('host-reply')), findsNothing);
      await tapVisible(tester, find.byTooltip('Back'));
      expect(find.text('Replied'), findsOneWidget);

      final session = tester
          .element(find.byType(Scaffold).first)
          .read<AppSessionProvider>();
      session.signOut();
      router.go('/sign-in');
      await tester.pumpAndSettle();
      await enterEmail(tester);
      await verifyEmail(tester);
      router.go('/activity');
      await tester.pumpAndSettle();
      expect(find.text('Replied'), findsOneWidget);
      await tapVisible(tester, find.byType(EnquiryCard));
      expect(find.text('Reply'), findsOneWidget);
      expect(find.text('Yes, we can arrange a village visit.'), findsOneWidget);
      expect(find.text('Replied by Village host'), findsOneWidget);
      expect(find.text('Send reply'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'reply sends once while pending and does not offer another response',
    (tester) async {
      final fixtures = await pumpEnquiries(tester, host: true);
      fixtures.enquiries.records.add(enquiryFixture());
      final pending = Completer<Enquiry>();
      fixtures.enquiries.replier = () => pending.future;
      await signInVillager(tester, '9000000003');
      GoRouter.of(tester.element(find.byType(Scaffold).first))
          .go('/villager/workspace/enquiries/1');
      await tester.pumpAndSettle();
      await enterRequestField(
        tester,
        'host-reply',
        'You are welcome to visit.',
      );
      final send = find.text('Send reply');
      await tester.ensureVisible(send);
      await tester.tap(send);
      await tester.pump();
      await tester.tap(find.text('Sending reply...'));
      await tester.pump();
      expect(fixtures.enquiries.replyRequests, hasLength(1));
      pending.complete(
        enquiryFixture(
          reply: EnquiryReply(
            message: 'You are welcome to visit.',
            name: 'Village host',
            repliedAt: DateTime(2026, 12, 10, 13),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Replied'), findsOneWidget);
      expect(find.text('Send reply'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'another host response refreshes the enquiry after a reply conflict',
    (tester) async {
      final fixtures = await pumpEnquiries(tester, host: true);
      fixtures.enquiries.records.add(enquiryFixture());
      fixtures.enquiries.replier = () async {
        fixtures.enquiries.records[0] = enquiryFixture(
          reply: EnquiryReply(
            message: 'The visit is confirmed.',
            name: 'Another host',
            repliedAt: DateTime(2026, 12, 10, 13),
          ),
        );
        throw fixtures.enquiries.failure(
          409,
          'This enquiry has already been answered. Refresh to see the reply.',
        );
      };
      await signInVillager(tester, '9000000003');
      GoRouter.of(tester.element(find.byType(Scaffold).first))
          .go('/villager/workspace/enquiries/1');
      await tester.pumpAndSettle();
      await enterRequestField(tester, 'host-reply', 'A competing response.');
      await tapVisible(tester, find.text('Send reply'));
      expect(find.text('The visit is confirmed.'), findsOneWidget);
      expect(find.text('Replied by Another host'), findsOneWidget);
      expect(find.text('Send reply'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  for (final size in [
    const Size(320, 700),
    const Size(390, 844),
    const Size(640, 360),
  ]) {
    testWidgets('host reply fits $size with large text and keyboard', (
      tester,
    ) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetViewInsets);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final fixtures = await pumpEnquiries(tester, host: true);
      fixtures.enquiries.records.add(enquiryFixture());
      await signInVillager(tester, '9000000003');
      GoRouter.of(tester.element(find.byType(Scaffold).first))
          .go('/villager/workspace/enquiries/1');
      await tester.pumpAndSettle();
      tester.view.viewInsets = FakeViewPadding(
        bottom: size.height < 500 ? 120 : 260,
      );
      await tester.pumpAndSettle();
      await enterRequestField(
        tester,
        'host-reply',
        'Please visit our workshop in the morning.',
      );
      await tapVisible(tester, find.text('Send reply'));
      tester.view.resetViewInsets();
      await tester.pumpAndSettle();
      expect(find.text('Reply'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets(
      'enquiry form and saved detail fit $size with large text and keyboard',
      (tester) async {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1;
        tester.platformDispatcher.textScaleFactorTestValue = 2;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        addTearDown(tester.view.resetViewInsets);
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        await pumpEnquiries(tester);
        await openForm(tester);
        tester.view.viewInsets = FakeViewPadding(
          bottom: size.height < 500 ? 120 : 260,
        );
        await tester.pumpAndSettle();
        await enterRequestField(tester, 'request-name', 'Mira');
        await enterRequestField(
          tester,
          'enquiry-message',
          'Please share details about the trail.',
        );
        await tapVisible(tester, find.byKey(const Key('submit-enquiry')));
        tester.view.resetViewInsets();
        await tester.pumpAndSettle();
        expect(find.text('Enquiry sent'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  }
}

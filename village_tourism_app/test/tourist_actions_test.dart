import 'helpers/fake_location_repository.dart';
import 'helpers/fake_tourist_catalog_repository.dart';
import 'helpers/fake_tourist_repository.dart';
import 'helpers/fake_villager_content_repository.dart';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:setu/app.dart';
import 'package:setu/screens/activity/activity_screen.dart';
import 'package:setu/screens/activity/widgets/activity_card.dart';
import 'package:setu/screens/activity_details/activity_details_screen.dart';
import 'package:setu/screens/listing_request/listing_request_screen.dart';
import 'package:setu/screens/not_found/not_found_screen.dart';
import 'package:setu/screens/request_confirmation/request_confirmation_screen.dart';
import 'package:setu/screens/tourist_sign_in/tourist_sign_in_screen.dart';
import 'package:setu/providers/tourist_activity_provider.dart';
import 'package:setu/providers/tourist_session_provider.dart';

import 'helpers/tourist_access_helpers.dart';
import 'helpers/tourist_action_helpers.dart';

void main() {
  testWidgets(
    'a new confirmation reveals the request despite the previous filter',
    (tester) async {
      await openSignedInRequest(tester, 'homestay');
      await enterRequestField(tester, 'request-name', 'Arun');
      await enterRequestField(
        tester,
        'request-message',
        'Please share stay details.',
      );
      await tapVisible(tester, find.byKey(const Key('submit-request')));
      await tapVisible(tester, find.text('View My Activity'));
      await tapVisible(tester, find.text('Events'));
      final router = GoRouter.of(tester.element(find.byType(ActivityScreen)));
      router.go('/listings/heritage-walk/request');
      await tester.pumpAndSettle();
      await enterRequestField(tester, 'request-name', 'Arun');
      await enterRequestField(
        tester,
        'request-message',
        'Please share the walk details.',
      );
      await tapVisible(tester, find.byKey(const Key('submit-request')));
      await tapVisible(tester, find.text('View My Activity'));
      expect(find.byType(ActivityCard), findsNWidgets(2));
      expect(find.text('Walk the heritage lanes of Maluti'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'guest RSVP resumes after OTP, requires name and prevents duplicates',
    (tester) async {
      tester.platformDispatcher.defaultRouteNameTestValue =
          '/listings/gotipua-evening';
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
      await tapVisible(tester, find.text('Register for event'));
      expect(find.byType(TouristSignInScreen), findsOneWidget);
      await enterEmail(tester);
      await tapVisible(tester, find.text('Change email'));
      await enterEmail(tester, 'traveller@example.com');
      await verifyEmail(tester);
      expect(find.byType(ListingRequestScreen), findsOneWidget);
      expect(find.text('An evening of Gotipua dance'), findsOneWidget);
      expect(find.byKey(const Key('request-message')), findsNothing);
      await tapVisible(tester, find.byKey(const Key('submit-request')));
      expect(
        find.text('Enter your name so the host knows who you are.'),
        findsOneWidget,
      );
      await enterRequestField(tester, 'request-name', 'Arun');
      await tapVisible(tester, find.byKey(const Key('submit-request')));
      expect(find.byType(RequestConfirmationScreen), findsOneWidget);
      expect(find.text('Registration saved'), findsOneWidget);
      expect(find.text('Registered'), findsOneWidget);
      expect(find.textContaining('Nothing is sent to a host'), findsOneWidget);
      final context = tester.element(find.byType(RequestConfirmationScreen));
      expect(context.read<TouristActivityProvider>().activities, hasLength(1));
      await tapVisible(tester, find.text('View My Activity'));
      expect(find.byType(ActivityCard), findsOneWidget);
      await tapVisible(tester, find.byType(ActivityCard));
      expect(find.byType(ActivityDetailsScreen), findsOneWidget);
      await tapVisible(tester, find.text('View listing'));
      await tapVisible(tester, find.text('View registration'));
      expect(find.byType(ActivityDetailsScreen), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  for (final listingId in ['pipili-applique', 'heritage-walk', 'homestay']) {
    testWidgets(
      '$listingId enquiry validates, saves and appears in My Activity',
      (tester) async {
        await openSignedInRequest(tester, listingId);
        await enterRequestField(tester, 'request-name', 'Mira');
        await enterRequestField(tester, 'request-phone', 'bad');
        await enterRequestField(tester, 'request-message', 'short');
        await tapVisible(tester, find.byKey(const Key('submit-request')));
        expect(
          find.text('Enter a valid phone number with 7–15 digits.'),
          findsOneWidget,
        );
        expect(find.text('Please add at least 10 characters.'), findsOneWidget);
        await enterRequestField(tester, 'request-phone', '');
        await enterRequestField(
          tester,
          'request-message',
          'Please share more details about this experience.',
        );
        await tapVisible(tester, find.byKey(const Key('submit-request')));
        expect(find.text('Enquiry saved'), findsOneWidget);
        expect(find.text('Awaiting response'), findsOneWidget);
        expect(
          find.text('Please share more details about this experience.'),
          findsOneWidget,
        );
        await tapVisible(tester, find.text('View My Activity'));
        expect(find.byType(ActivityCard), findsOneWidget);
        await tapVisible(tester, find.text('Events'));
        expect(find.byType(ActivityCard), findsNothing);
        expect(find.text('Nothing here yet'), findsOneWidget);
        await tapVisible(tester, find.text('Enquiries'));
        expect(find.byType(ActivityCard), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets(
    'My Activity sign-in returns to an empty list with opt-in samples',
    (tester) async {
      tester.platformDispatcher.defaultRouteNameTestValue = '/activity';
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
      await tapVisible(tester, find.text('Sign in with email'));
      await enterEmail(tester);
      await verifyEmail(tester);
      expect(find.byType(ActivityScreen), findsOneWidget);
      expect(find.byType(ActivityCard), findsNothing);
      await tapVisible(tester, find.text('Preview sample activity'));
      expect(find.byType(ActivityCard), findsNWidgets(3));
      expect(find.text('Sample'), findsNWidgets(3));
      await tapVisible(tester, find.text('Events'));
      expect(find.byType(ActivityCard), findsOneWidget);
      await tapVisible(tester, find.text('Enquiries'));
      expect(find.byType(ActivityCard), findsNWidgets(2));
      await tapVisible(tester, find.text('Replied'));
      expect(find.text('Sample activity'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Host reply'),
        160,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Replied'), findsOneWidget);
      expect(
        find.textContaining('Our applique pieces are handmade in Pipili'),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'private deep links and missing requests cannot expose another account',
    (tester) async {
      await openSignedInRequest(tester, 'homestay');
      await enterRequestField(tester, 'request-name', 'Arun');
      await enterRequestField(
        tester,
        'request-message',
        'Please share more details.',
      );
      await tapVisible(tester, find.byKey(const Key('submit-request')));
      final context = tester.element(find.byType(RequestConfirmationScreen));
      final provider = context.read<TouristActivityProvider>();
      final session = context.read<TouristSessionProvider>();
      final router = GoRouter.of(context);
      final id = provider.activities.single.id;
      session.signOut();
      await tester.pumpAndSettle();
      expect(find.byType(TouristSignInScreen), findsOneWidget);
      expect(find.text('Arun'), findsNothing);
      router.go('/activity/$id');
      await tester.pumpAndSettle();
      expect(find.byType(TouristSignInScreen), findsOneWidget);
      await enterEmail(tester, 'another@example.com');
      await verifyEmail(tester);
      expect(find.byType(NotFoundScreen), findsOneWidget);
      expect(find.text('Arun'), findsNothing);
      router.go('/listings/missing/request');
      await tester.pumpAndSettle();
      expect(find.byType(NotFoundScreen), findsOneWidget);
    },
  );
}

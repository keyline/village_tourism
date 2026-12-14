import 'helpers/fake_enquiry_repository.dart';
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
    'new enquiries appear together in My Activity without a registration filter',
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
    'guest event enquiry resumes after OTP and requires a name and message',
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
      await tapVisible(tester, find.text('Send enquiry'));
      expect(find.byType(TouristSignInScreen), findsOneWidget);
      await enterEmail(tester);
      await tapVisible(tester, find.text('Change email'));
      await enterEmail(tester, 'traveller@example.com');
      await verifyEmail(tester);
      expect(find.byType(ListingRequestScreen), findsOneWidget);
      expect(find.text('An evening of Gotipua dance'), findsOneWidget);
      expect(find.byKey(const Key('request-message')), findsOneWidget);
      await tapVisible(tester, find.byKey(const Key('submit-request')));
      expect(
        find.text('Enter your name so the host knows who you are.'),
        findsOneWidget,
      );
      await enterRequestField(tester, 'request-name', 'Arun');
      await enterRequestField(
        tester,
        'request-message',
        'Please share the event schedule and availability.',
      );
      await tapVisible(tester, find.byKey(const Key('submit-request')));
      expect(find.byType(RequestConfirmationScreen), findsOneWidget);
      expect(find.text('Enquiry saved'), findsOneWidget);
      expect(find.text('Awaiting response'), findsOneWidget);
      expect(find.textContaining('Nothing is sent to a host'), findsOneWidget);
      final context = tester.element(find.byType(RequestConfirmationScreen));
      expect(context.read<TouristActivityProvider>().activities, hasLength(1));
      await tapVisible(tester, find.text('View My Activity'));
      expect(find.byType(ActivityCard), findsOneWidget);
      await tapVisible(tester, find.byType(ActivityCard));
      expect(find.byType(ActivityDetailsScreen), findsOneWidget);
      await tapVisible(tester, find.text('View listing'));
      await tapVisible(tester, find.text('Send enquiry'));
      expect(find.byType(ListingRequestScreen), findsOneWidget);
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
        expect(find.byType(ActivityCard), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets(
    'My Activity sign-in returns to a real empty inbox without sample data',
    (tester) async {
      tester.platformDispatcher.defaultRouteNameTestValue = '/activity';
      addTearDown(tester.platformDispatcher.clearDefaultRouteNameTestValue);
      await tester.pumpWidget(
        TourismApp(
          enquiryRepository: FakeEnquiryRepository(),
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
      expect(find.text('Make room for a new story'), findsOneWidget);
      expect(find.text('Preview sample activity'), findsNothing);
      expect(find.byType(ActivityCard), findsNothing);
      expect(find.textContaining('Demo mode'), findsNothing);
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

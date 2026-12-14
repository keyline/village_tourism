import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:setu/models/tourist_listing.dart';
import 'package:setu/screens/not_found/not_found_screen.dart';
import 'package:setu/screens/enquiries/enquiry_details_screen.dart';
import 'package:setu/widgets/enquiry_card.dart';

import 'enquiry_flow_test.dart' show pumpEnquiries, openForm;
import 'helpers/tourist_action_helpers.dart';

const eventForEnquiries = TouristListing(
  id: 9,
  module: 'events',
  name: 'Village festival',
  state: 'Odisha',
  district: 'Koraput',
  villages: ['Dasmantpur'],
  details: {'When': 'January - February'},
  canEnquire: true,
);

void main() {
  testWidgets(
    'event enquiries require a message, send once and appear in My Activity',
    (tester) async {
      final fixtures = await pumpEnquiries(tester, listing: eventForEnquiries);
      expect(find.text('Register for event'), findsNothing);
      expect(find.byKey(const Key('register-event-button')), findsNothing);
      expect(find.textContaining('Registration closes'), findsNothing);
      await openForm(tester);
      await enterRequestField(tester, 'request-name', 'Mira');
      await tapVisible(tester, find.byKey(const Key('submit-enquiry')));
      expect(fixtures.enquiries.records, isEmpty);
      await enterRequestField(
        tester,
        'enquiry-message',
        'Please share the festival timings and access information.',
      );
      await tapVisible(tester, find.byKey(const Key('submit-enquiry')));
      expect(find.byType(EnquiryDetailsScreen), findsOneWidget);
      expect(fixtures.enquiries.records.single.module, 'events');
      expect(fixtures.enquiries.records.single.contentId, 9);
      expect(find.text('Enquiry sent'), findsOneWidget);
      await tapVisible(tester, find.text('View My Activity'));
      expect(find.byType(EnquiryCard), findsOneWidget);
      expect(find.widgetWithText(ChoiceChip, 'Events'), findsNothing);
      final router = GoRouter.of(tester.element(find.byType(Scaffold).first));
      router.go('/registrations/123');
      await tester.pumpAndSettle();
      expect(find.byType(NotFoundScreen), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  for (final path in [
    '/discover/events/9/register',
    '/villager/workspace/registrations',
    '/villager/workspace/registrations/123',
  ]) {
    testWidgets('removed registration route $path is unavailable', (
      tester,
    ) async {
      await pumpEnquiries(tester, listing: eventForEnquiries);
      final router = GoRouter.of(tester.element(find.byType(Scaffold).first));
      router.go(path);
      await tester.pumpAndSettle();
      expect(find.byType(NotFoundScreen), findsOneWidget);
      expect(find.text('Confirm registration'), findsNothing);
    });
  }
}

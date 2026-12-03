import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:setu/data/demo_listings.dart';
import 'package:setu/data/demo_tourist_activities.dart';
import 'package:setu/models/tourist_activity.dart';
import 'package:setu/models/tourist_profile.dart';
import 'package:setu/screens/activity_details/widgets/activity_record_details.dart';
import 'package:setu/screens/activity_details/widgets/host_reply_card.dart';
import 'package:setu/theme/app_theme.dart';
import 'package:setu/widgets/account_page_layout.dart';

TouristActivity activity({String reply = '', bool isEvent = false}) =>
    TouristActivity(
      id: 'TEST-1',
      email: 'traveller@example.com',
      name: 'Arun',
      phone: '',
      listing: listingById(isEvent ? 'gotipua-evening' : 'homestay')!,
      createdAt: DateTime(2026, 12, 1),
      message: 'Please share stay details.',
      hostReply: reply,
      repliedAt: DateTime(2026, 12, 2, 10),
    );

void main() {
  test('Replied requires a nonempty host response on an enquiry', () {
    expect(activity().status, ActivityStatus.pending);
    expect(activity(reply: '  ').status, ActivityStatus.pending);
    expect(
      activity(reply: 'Thank you for your enquiry.').status,
      ActivityStatus.replied,
    );
    expect(activity(reply: 'Thank you.', isEvent: true).hasReply, isFalse);
    expect(
      activity(reply: 'Thank you.', isEvent: true).status,
      ActivityStatus.registered,
    );
    final samples = sampleActivities(
      const TouristProfile(email: 'traveller@example.com'),
      DateTime(2026, 12, 3),
    );
    final replied = samples.singleWhere(
      (item) => item.status == ActivityStatus.replied,
    );
    expect(replied.isSample, isTrue);
    expect(replied.repliedAt!.isAfter(replied.createdAt), isTrue);
  });

  testWidgets('pending enquiries have no reply card', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(body: ActivityRecordDetails(activity: activity())),
      ),
    );
    expect(find.byType(HostReplyCard), findsNothing);
    expect(find.text('Awaiting response'), findsOneWidget);
  });

  for (final size in [
    const Size(320, 700),
    const Size(390, 844),
    const Size(640, 360),
    const Size(1024, 768),
  ]) {
    testWidgets('host reply fits $size with large text', (tester) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final record = sampleActivities(
        const TouristProfile(email: 'traveller@example.com'),
        DateTime(2026, 12, 3),
      ).last;
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: AccountPageLayout(
            title: 'Enquiry',
            heading: 'Your enquiry',
            description: 'Review your request.',
            icon: Icons.mail_outline_rounded,
            child: ActivityRecordDetails(activity: record),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byType(HostReplyCard));
      await tester.pumpAndSettle();
      expect(find.text(record.hostReply), findsOneWidget);
      expect(find.text(record.listing.host), findsOneWidget);
      expect(find.text('1 Dec 2026 · 12:00 AM'), findsOneWidget);
      expect(find.text('Replied'), findsOneWidget);
      expect(find.byType(TextField), findsNothing);
      expect(tester.takeException(), isNull);
    });
  }
}

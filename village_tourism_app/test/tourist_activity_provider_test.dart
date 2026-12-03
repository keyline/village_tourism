import 'package:flutter_test/flutter_test.dart';
import 'package:setu/data/demo_listings.dart';
import 'package:setu/models/listing.dart';
import 'package:setu/models/tourist_activity.dart';
import 'package:setu/navigator/tourist_destination.dart';
import 'package:setu/providers/tourist_activity_provider.dart';
import 'package:setu/providers/tourist_session_provider.dart';

void main() {
  late TouristSessionProvider session;
  late TouristActivityProvider activities;
  final event = listingById('gotipua-evening')!;
  final stay = listingById('homestay')!;

  void signIn([String email = 'one@example.com']) {
    session.requestCode(email);
    session.verifyCode('123456');
  }

  setUp(() {
    session = TouristSessionProvider();
    activities = TouristActivityProvider(
      session,
      now: () => DateTime(2026, 12, 3),
    );
  });
  tearDown(() {
    activities.dispose();
    session.dispose();
  });

  test('submission requires authentication and valid contact details', () {
    expect(
      activities.submit(listing: event, name: 'Arun', phone: '').error,
      isNotNull,
    );
    signIn();
    expect(
      activities.submit(listing: event, name: '  ', phone: '').error,
      isNotNull,
    );
    expect(
      activities.submit(listing: event, name: 'Arun', phone: 'bad').error,
      isNotNull,
    );
    expect(activities.activities, isEmpty);
    final result = activities.submit(listing: event, name: ' Arun ', phone: '');
    expect(result.error, isNull);
    expect(result.activity!.status, ActivityStatus.registered);
    expect(result.activity!.name, 'Arun');
    expect(result.activity!.email, 'one@example.com');
    expect(session.profile!.name, 'Arun');
    expect(session.profile!.phone, isEmpty);
  });

  test('RSVP is unique per tourist and preserves the original reference', () {
    signIn();
    final first = activities
        .submit(listing: event, name: 'Arun', phone: '')
        .activity;
    final second = activities
        .submit(listing: event, name: 'Arun', phone: '')
        .activity;
    expect(second, same(first));
    expect(activities.activities, hasLength(1));
    expect(activities.registrationFor(event), first);
  });

  test(
    'enquiries validate trimmed length and support every non-event type',
    () {
      signIn();
      for (final listing in demoListings.where(
        (item) => item.type != ListingType.event,
      )) {
        expect(
          activities
              .submit(
                listing: listing,
                name: 'Arun',
                phone: '',
                message: 'short',
              )
              .error,
          isNotNull,
        );
        expect(
          activities
              .submit(
                listing: listing,
                name: 'Arun',
                phone: '',
                message: 'x' * 1001,
              )
              .error,
          isNotNull,
        );
        final result = activities.submit(
          listing: listing,
          name: 'Arun',
          phone: '+44 7700 900123',
          message: '  Please share more details.  ',
        );
        expect(result.error, isNull);
        expect(result.activity!.message, 'Please share more details.');
        expect(result.activity!.status, ActivityStatus.pending);
      }
      expect(activities.activities, hasLength(4));
    },
  );

  test('events cannot be registered at or after their start time', () {
    signIn();
    final closed = TouristActivityProvider(
      session,
      now: () => event.eventDate!,
    );
    addTearDown(closed.dispose);
    expect(closed.registrationOpen(event), isFalse);
    expect(
      closed.submit(listing: event, name: 'Arun', phone: '').error,
      contains('closed'),
    );
    expect(closed.activities, isEmpty);
  });

  test(
    'records are private to the verified email and reset with app storage',
    () {
      signIn();
      final first = activities
          .submit(
            listing: stay,
            name: 'Arun',
            phone: '',
            message: 'Please share stay details.',
          )
          .activity!;
      session.signOut();
      expect(activities.activities, isEmpty);
      expect(activities.activityById(first.id), isNull);
      signIn('two@example.com');
      expect(activities.activityById(first.id), isNull);
      activities.loadSamples();
      final second = activities
          .submit(listing: event, name: 'Mira', phone: '')
          .activity!;
      expect(second.id, isNot(first.id));
      session.signOut();
      signIn();
      expect(activities.activities, [first]);
      expect(activities.activityById(second.id), isNull);
      final restarted = TouristActivityProvider(session);
      addTearDown(restarted.dispose);
      expect(restarted.activities, isEmpty);
    },
  );

  test(
    'samples are opt-in, labelled, idempotent and do not block a real RSVP',
    () {
      activities.loadSamples();
      expect(activities.activities, isEmpty);
      signIn();
      expect(activities.activities, isEmpty);
      activities.loadSamples();
      activities.loadSamples();
      expect(activities.activities, hasLength(3));
      expect(activities.activities.every((item) => item.isSample), isTrue);
      expect(
        activities.activities.map((item) => item.status).toSet(),
        ActivityStatus.values.toSet(),
      );
      expect(activities.registrationFor(event), isNull);
      activities.submit(listing: event, name: 'Arun', phone: '');
      expect(activities.activities.first.isSample, isFalse);
    },
  );

  test(
    'sign-in return destinations reject external and unrelated locations',
    () {
      for (final value in [
        '/activity',
        '/activity/SETU-0001',
        '/activity/SETU-0001/confirmation',
        '/listings/homestay/request',
      ]) {
        expect(touristDestination(value), value);
      }
      for (final value in [
        null,
        'https://example.com/activity',
        '//example.com/activity',
        '/profile',
        '/activity/../profile',
        '/activity/SETU-1?next=https://example.com',
        '/listings/missing/request',
        '/activity#test',
      ]) {
        expect(touristDestination(value), isNull);
      }
    },
  );
}

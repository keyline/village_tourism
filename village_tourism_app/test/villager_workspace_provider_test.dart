import 'helpers/fake_tourist_repository.dart';
import 'helpers/fake_listing_repository.dart';
import 'helpers/fake_villager_repository.dart';

import 'package:flutter_test/flutter_test.dart';
import 'package:setu/data/demo_locations.dart';
import 'package:setu/data/demo_villager_accounts.dart';
import 'package:setu/data/demo_villager_workspace.dart';
import 'package:setu/data/listing_editor_options.dart';
import 'package:setu/models/listing.dart';
import 'package:setu/models/listing_category.dart';
import 'package:setu/models/tourist_activity.dart';
import 'package:setu/models/village.dart';
import 'package:setu/models/villager_application.dart';
import 'package:setu/models/villager_listing.dart';
import 'package:setu/models/villager_registration.dart';
import 'package:setu/providers/tourist_activity_provider.dart';
import 'package:setu/providers/tourist_session_provider.dart';
import 'package:setu/providers/villager_onboarding_provider.dart';
import 'package:setu/providers/villager_workspace_provider.dart';

void main() async {
  late TouristSessionProvider tourist;
  late TouristActivityProvider activities;
  late VillagerOnboardingProvider session;
  late VillagerWorkspaceProvider workspace;
  final now = DateTime(2026, 12, 3);
  Listing listing({
    ListingType type = ListingType.product,
    String title = 'A handmade village gift',
    String description = 'A handmade gift created by our village artists.',
    int price = 250,
    Village village = raghurajpurVillage,
    String? category,
    String? unit,
    String image = 'assets/images/craft.jpg',
    List<String> photos = const [],
    DateTime? start,
    DateTime? end,
    String venue = 'Village community courtyard',
  }) => Listing(
    id: 'foreign',
    title: title,
    description: description,
    type: type,
    category: category ?? ListingCategory.namesByType[type]!,
    categoryId: fakeListingCategories
        .where(
          (item) =>
              item.name == (category ?? ListingCategory.namesByType[type]!),
        )
        .firstOrNull
        ?.id,
    village: village,
    image: image,
    additionalImages: photos,
    price: price,
    priceUnit: unit ?? listingPriceUnits[type]!.first,
    host: 'Forged name',
    distanceKm: 999,
    eventDate:
        start ?? (type == ListingType.event ? DateTime(2027, 1, 15, 10) : null),
    eventEndDate: end,
    eventVenue: venue,
  );
  Future<void> signIn([String phone = '9000000003']) async {
    await session.requestCode(phone);
    await session.verifyCode('123456');
    await workspace.refresh();
    while (workspace.isLoading) {
      await Future<void>.delayed(Duration.zero);
    }
  }

  setUp(() async {
    tourist = testTouristProvider();
    activities = TouristActivityProvider(
      tourist,
      now: () => now,
      initialActivities: demoHostRequests(),
    );
    session = testVillagerProvider(
      initialApplications: [
        ...demoVillagerApplications,
        VillagerApplication(
          registration: const VillagerRegistration(
            firstName: 'Other host',
            phone: '9000000004',
            address: 'Another lane, Raghurajpur',
            village: raghurajpurVillage,
          ),
          submittedAt: now,
          status: VillagerApprovalStatus.approved,
        ),
      ],
    );
    workspace = testWorkspaceProvider(
      session,
      activities,
      now: () => now,
      initialListings: [
        ...demoVillagerListings,
        VillagerListing(
          ownerPhone: '9000000004',
          listing: listing(),
          status: ListingApprovalStatus.approved,
          updatedAt: now,
        ),
      ],
    );
  });
  tearDown(() async {
    workspace.dispose();
    activities.dispose();
    session.dispose();
    tourist.dispose();
  });

  test('only approved profiles can read or change workspace data', () async {
    for (final phone in [null, '9000000001', '9000000002']) {
      if (phone != null) await signIn(phone);
      expect(workspace.canManage, isFalse);
      expect(workspace.listings, isEmpty);
      expect(workspace.received, isEmpty);
      expect((await workspace.submit(listing())).error, isNotNull);
      expect((await workspace.deactivate('pattachitra')), isNotNull);
      expect(workspace.reply('HOST-ENQ-1', 'Hello'), isNotNull);
      session.signOut();
    }
    await signIn();
    expect(workspace.canManage, isTrue);
    expect(
      await session.submitRegistration(session.application!.registration),
      isNotNull,
    );
    expect(session.isApproved, isTrue);
  });

  test(
    'new listings of all four types remain pending and canonicalize ownership',
    () async {
      await signIn();
      final ids = <String>{};
      for (final type in ListingType.values) {
        final result = (await workspace.submit(listing(type: type)));
        expect(result.error, isNull);
        expect(result.item!.status, ListingApprovalStatus.pending);
        expect(result.item!.ownerPhone, '9000000003');
        expect(result.item!.listing.host, 'Bina');
        expect(result.item!.listing.village, raghurajpurVillage);
        expect(result.item!.listing.distanceKm, 0);
        expect(
          workspace.publicListings.any(
            (item) => item.id == result.item!.listing.id,
          ),
          isFalse,
        );
        ids.add(result.item!.listing.id);
      }
      expect(ids, hasLength(4));
    },
  );

  test('submission validates text, price, categories, village, photos and event schedule', () async {
    await signIn();
    for (final invalid in [
      listing(title: 'a'),
      listing(description: 'short'),
      listing(price: -1),
      listing(price: 10000001),
      listing(category: 'Unknown'),
      listing(category: 'Service'),
      listing(unit: 'invalid'),
      listing(village: amadubiVillage),
      listing(image: ''),
      listing(photos: ['assets/images/craft.jpg']),
      listing(photos: listingSamplePhotos.keys.skip(1).toList()),
      listing(type: ListingType.event, start: now),
      listing(type: ListingType.event, venue: ''),
      listing(type: ListingType.event, end: DateTime(2027, 1, 14)),
    ]) {
      expect((await workspace.submit(invalid)).error, isNotNull);
    }
    expect(workspace.listings, hasLength(4));
    expect((await workspace.submit(listing(price: 0))).error, isNull);
  });

  test('editing approved or rejected listings requires review again and clears feedback', () async {
    await signIn();
    expect(
      workspace.publicListings.any((item) => item.id == 'pattachitra'),
      isTrue,
    );
    final edit = (await workspace.submit(
      listing(title: 'Updated village painting'),
      id: 'pattachitra',
    ));
    expect(edit.error, isNull);
    expect(edit.item!.listing.id, 'pattachitra');
    expect(edit.item!.status, ListingApprovalStatus.pending);
    expect(
      workspace.publicListings.any((item) => item.id == 'pattachitra'),
      isFalse,
    );
    final retry = (await workspace.submit(
      listing(type: ListingType.accommodation),
      id: 'host-family-stay',
    ));
    expect(retry.error, isNull);
    expect(retry.item!.status, ListingApprovalStatus.pending);
    expect(retry.item!.rejectionReason, isEmpty);
    expect(
      (await workspace.submit(
        listing(type: ListingType.event),
        id: 'pattachitra',
      )).error,
      isNotNull,
    );
  });

  test('deactivating hides a listing and keeps requests until explicit reactivation', () async {
    await signIn();
    final requests = workspace.received.length;
    expect((await workspace.deactivate('pattachitra')), isNull);
    expect(
      workspace.listingById('pattachitra')!.status,
      ListingApprovalStatus.retired,
    );
    expect(
      workspace.publicListings.any((item) => item.id == 'pattachitra'),
      isFalse,
    );
    expect(workspace.received, hasLength(requests));
    expect(
      (await workspace.submit(listing(), id: 'pattachitra')).error,
      isNotNull,
    );
    expect((await workspace.deactivate('pattachitra')), isNotNull);
    final restored = await workspace.submit(
      listing(),
      id: 'pattachitra',
      reactivate: true,
    );
    expect(restored.error, isNull);
    expect(restored.item!.status, ListingApprovalStatus.pending);
    expect(workspace.received, hasLength(requests));
    expect(
      workspace.publicListings.any((item) => item.id == 'pattachitra'),
      isFalse,
    );
  });

  test(
    'another approved host cannot access or mutate listings and enquiries',
    () async {
      await signIn('9000000004');
      expect(workspace.listings, hasLength(1));
      expect(workspace.listingById('pattachitra'), isNull);
      expect(
        (await workspace.submit(listing(), id: 'pattachitra')).error,
        isNotNull,
      );
      expect((await workspace.deactivate('pattachitra')), isNotNull);
      expect(workspace.received, isEmpty);
      expect(workspace.reply('HOST-ENQ-1', 'Hello'), isNotNull);
      session.signOut();
      await signIn();
      expect(workspace.listings, hasLength(4));
      expect(workspace.received, hasLength(3));
    },
  );

  test('reply updates the matching tourist record once and stays private across sessions', () async {
    await signIn();
    expect(workspace.reply('HOST-ENQ-1', ' '), isNotNull);
    expect(workspace.reply('HOST-ENQ-1', 'x' * 2001), isNotNull);
    expect(workspace.reply('HOST-RSVP-1', 'Hello'), isNull);
    expect(workspace.requestById('HOST-RSVP-1')!.hasReply, isTrue);
    expect(
      workspace.reply(
        'HOST-ENQ-1',
        '  Please visit our workshop on Saturday.  ',
      ),
      isNull,
    );
    expect(workspace.reply('HOST-ENQ-1', 'Another reply'), isNotNull);
    await tourist.requestCode('visitor@example.com');
    await tourist.verifyCode('123456');
    expect(
      activities.activityById('HOST-ENQ-1')!.status,
      ActivityStatus.replied,
    );
    expect(
      activities.activityById('HOST-ENQ-1')!.hostReply,
      'Please visit our workshop on Saturday.',
    );
    expect(activities.activityById('HOST-ENQ-1')!.repliedAt, now);
    tourist.signOut();
    await tourist.requestCode('someone@example.com');
    await tourist.verifyCode('123456');
    expect(activities.activities, isEmpty);
    session.signOut();
    expect(workspace.received, isEmpty);
    await signIn();
    expect(workspace.requestById('HOST-ENQ-1')!.hasReply, isTrue);
  });

  test(
    'new tourist enquiries including events reach only their listing owner',
    () async {
      await signIn();
      await tourist.requestCode('new-visitor@example.com');
      await tourist.verifyCode('123456');
      final product = workspace.publicListings.firstWhere(
        (item) => item.id == 'pattachitra',
      );
      final event = workspace.publicListings.firstWhere(
        (item) => item.id == 'gotipua-evening',
      );
      final enquiry = activities
          .submit(
            listing: product,
            name: 'Leela',
            phone: '',
            message: 'Please share the available painting sizes.',
          )
          .activity!;
      final rsvp = activities
          .submit(
            listing: event,
            name: 'Leela',
            phone: '',
            message: 'Please share the festival schedule and meeting point.',
          )
          .activity!;
      expect(workspace.requestById(enquiry.id), same(enquiry));
      expect(workspace.requestById(rsvp.id), same(rsvp));
      activities.loadSamples();
      expect(workspace.received, hasLength(5));
      session.signOut();
      await signIn('9000000004');
      expect(workspace.received, isEmpty);
      session.signOut();
      await signIn();
      expect(
        workspace.reply(
          enquiry.id,
          'Small and medium paintings are available.',
        ),
        isNull,
      );
      expect(activities.activityById(enquiry.id)!.hasReply, isTrue);
    },
  );

  test(
    'approved listing still stays hidden if its owner profile is pending',
    () async {
      final gated = testWorkspaceProvider(
        session,
        activities,
        initialListings: [
          VillagerListing(
            ownerPhone: '9000000001',
            listing: listing(),
            status: ListingApprovalStatus.approved,
            updatedAt: now,
          ),
        ],
      );
      addTearDown(gated.dispose);
      expect(gated.publicListings.any((item) => item.id == 'foreign'), isFalse);
    },
  );
}

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:setu/models/villager_content.dart';
import 'package:setu/models/tourist_listing.dart';
import 'package:setu/screens/listing_details/widgets/listing_details_content.dart';
import 'package:setu/navigator/app_routes.dart';
import 'package:setu/screens/villager_approval/villager_approval_screen.dart';
import 'package:setu/screens/villager_content/villager_content_details_screen.dart';
import 'package:setu/screens/villager_content/villager_content_editor_screen.dart';

import 'helpers/content_test_helpers.dart';
import 'helpers/fake_villager_content_repository.dart';
import 'helpers/tourist_action_helpers.dart';

VillagerContentRecord sample(
  String module, {
  int id = 7,
  ContentStatus status = ContentStatus.pending,
  TouristListing? preview,
}) => VillagerContentRecord(
  id: id,
  module: module,
  name: 'Village craft experience $id',
  status: status,
  preview: preview,
  version: 1,
  updatedAt: DateTime(2026, 12, 9, 13),
  values: {
    'name': 'Village craft experience $id',
    'description': 'Discover handmade crafts with our village community.',
    'short_description': 'Meet the local makers.',
    'state_id': 21,
    'district_id': 42,
    'village_ids': [41],
    'types': [
      module == 'tours'
          ? 'Craft'
          : module == 'events'
          ? 'Festival'
          : 'Natural Heritage',
    ],
    'community_ids': [1],
    'offering_type_ids': [1],
    'product_category_ids': [1],
    'accommodation_type_id': '1',
    'taluka_id': '1',
    'contact_numbers': ['9876543210'],
    'location_text': 'Village community centre',
    'time_mode': 'months',
    'from_month': '1',
    'to_month': '2',
    'youtube_video_urls': ['https://youtu.be/dQw4w9WgXcQ'],
  },
  displayValues: const {
    'village_ids': 'Dasmantpur',
    'district_id': 'Koraput',
    'state_id': 'Odisha',
    'community_ids': 'Community artisans',
    'offering_type_ids': 'Handmade crafts',
    'product_category_ids': 'Handloom',
    'taluka_id': 'Jeypore',
    'accommodation_type_id': 'Homestay',
  },
  photos: const [
    ContentPhoto(id: 8, description: 'The craft workshop'),
    ContentPhoto(id: 9, description: 'Meet our makers'),
  ],
);

Future<void> openSection(
  WidgetTester tester,
  FakeVillagerContentRepository repository,
  String module,
) async {
  await openContentWorkspace(tester, repository: repository);
  GoRouter.of(tester.element(find.byType(Scaffold).first)).goNamed(
    AppRoutes.villagerContentSection,
    pathParameters: {'module': module},
  );
  await tester.pumpAndSettle();
}

void main() {
  for (final status in ContentStatus.values) {
    testWidgets(
      '${status.name} owner uses the shared detail layout and a fixed edit action',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final repository = FakeVillagerContentRepository();
        repository.items['events'] = [
          sample(
            'events',
            status: status,
            preview: const TouristListing(
              id: 7,
              module: 'events',
              name: 'Village craft experience 7',
              state: 'Odisha',
              district: 'Koraput',
              villages: ['Dasmantpur'],
              types: ['Festival'],
              description: 'Readable long description',
              details: {'When': 'December'},
            ),
          ),
        ];
        await openSection(tester, repository, 'events');
        await tapVisible(tester, find.byKey(const Key('view-content-7')));
        expect(find.byType(ListingDetailsContent), findsOneWidget);
        expect(
          find.text('Private preview'),
          status == ContentStatus.approved ? findsNothing : findsOneWidget,
        );
        expect(find.byKey(const Key('enquire-button')), findsNothing);
        expect(find.text('Call'), findsNothing);
        final edit = find.byKey(const Key('edit-preview-content'));
        expect(
          find.text(
            status == ContentStatus.deactivated
                ? 'Reactivate for review'
                : 'Edit listing',
          ),
          findsOneWidget,
        );
        final buttonTop = tester.getTopLeft(edit).dy;
        await tester.scrollUntilVisible(
          find.text('December'),
          120,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.text('When'), findsOneWidget);
        expect(find.text('Event schedule'), findsNothing);
        expect(find.text('From month'), findsNothing);
        expect(find.text('To month'), findsNothing);
        expect(find.text('Meet the local makers.'), findsNothing);
        expect(tester.getTopLeft(edit).dy, buttonTop);
        expect(repository.photoThumbnailRequests, containsAll([false, true]));
        await tester.scrollUntilVisible(
          find.byTooltip('Open in Maps'),
          -120,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.byTooltip('Open in Maps'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets('private preview handles failed loading and refresh with retry', (
    tester,
  ) async {
    final repository = FakeVillagerContentRepository();
    repository.items['offerings'] = [sample('offerings')];
    repository.recordLoader = (_, _, _) async =>
        throw StateError('Unavailable');
    await openSection(tester, repository, 'offerings');

    await tapVisible(tester, find.byKey(const Key('view-content-7')));
    expect(find.text('Retry'), findsOneWidget);
    expect(find.byKey(const Key('content-preview-gallery')), findsNothing);
    repository.recordLoader = null;
    await tapVisible(tester, find.text('Retry'));
    expect(find.byKey(const Key('content-preview-gallery')), findsOneWidget);

    repository.recordLoader = (_, _, _) async =>
        throw StateError('Unavailable');
    await tester.drag(find.byType(ListView).first, const Offset(0, 500));
    await tester.pumpAndSettle();
    expect(find.text('Retry'), findsOneWidget);
    expect(tester.takeException(), isNull);
    repository.recordLoader = null;
    await tapVisible(tester, find.text('Retry'));
    expect(find.byKey(const Key('edit-preview-content')), findsOneWidget);
  });

  for (final module in contentSections) {
    testWidgets(
      '${module.label} View opens a read-only visitor-style preview and Edit opens the form',
      (tester) async {
        final repository = FakeVillagerContentRepository();
        repository.items[module.id] = [sample(module.id)];
        await openSection(tester, repository, module.id);
        expect(find.text('All (1)'), findsOneWidget);
        expect(find.text('Dasmantpur, Koraput, Odisha'), findsOneWidget);

        await tapVisible(tester, find.byKey(const Key('view-content-7')));

        expect(find.byType(VillagerContentDetailsScreen), findsOneWidget);
        expect(repository.photoThumbnailRequests, contains(false));
        expect(find.byType(TextFormField), findsNothing);
        expect(find.text('Private preview'), findsOneWidget);
        expect(find.text('Village craft experience 7'), findsWidgets);

        expect(find.textContaining('The craft workshop'), findsOneWidget);
        await tester.drag(
          find.byKey(const Key('content-preview-gallery')),
          const Offset(-500, 0),
        );
        await tester.pumpAndSettle();
        expect(find.textContaining('Meet our makers'), findsOneWidget);
        expect(find.text('2 / 2'), findsOneWidget);
        await tester.scrollUntilVisible(
          find.text('Dasmantpur, Koraput, Odisha'),
          120,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.text('Dasmantpur, Koraput, Odisha'), findsOneWidget);
        await tester.scrollUntilVisible(
          find.text('Discover handmade crafts with our village community.'),
          160,
          scrollable: find.byType(Scrollable).first,
        );
        if (module.id != 'accommodations') {
          expect(
            find.text('Discover handmade crafts with our village community.'),
            findsOneWidget,
          );
        }

        await tapVisible(tester, find.byKey(const Key('edit-preview-content')));

        expect(find.byType(VillagerContentEditorScreen), findsOneWidget);
        expect(find.text('Village craft experience 7'), findsWidgets);
        expect(repository.submissions, isEmpty);
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets(
    'status filters show matching records and keep counts for every status',
    (tester) async {
      final repository = FakeVillagerContentRepository();
      repository.items['offerings'] = [
        sample('offerings'),
        sample('offerings', id: 8, status: ContentStatus.approved),
      ];
      await openSection(tester, repository, 'offerings');

      await tapVisible(tester, find.byKey(const ValueKey('filter-approved')));

      expect(find.text('Village craft experience 8'), findsOneWidget);
      expect(find.text('Village craft experience 7'), findsNothing);
      expect(find.text('All (2)'), findsOneWidget);
      await tapVisible(
        tester,
        find.byKey(const ValueKey('filter-deactivated')),
      );
      expect(find.text('No inactive offerings.'), findsOneWidget);
      expect(
        find.text('Choose another filter to see your offerings.'),
        findsOneWidget,
      );
      expect(find.byKey(const Key('add-content')), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'preview renders readable details and opens YouTube without editing',
    (tester) async {
      const channel = MethodChannel('plugins.flutter.io/url_launcher');
      final launched = <String>[];
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) async {
            if (call.method == 'launch') {
              launched.add((call.arguments as Map)['url'] as String);
            }
            return true;
          });
      addTearDown(
        () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(channel, null),
      );
      final repository = FakeVillagerContentRepository();
      repository.items['offerings'] = [sample('offerings')];
      await openSection(tester, repository, 'offerings');
      await tapVisible(tester, find.byKey(const Key('view-content-7')));

      await tester.scrollUntilVisible(
        find.text('Handmade crafts'),
        120,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Handmade crafts'), findsOneWidget);
      await tapVisible(tester, find.byKey(const ValueKey('preview-video-0')));

      expect(launched, ['https://www.youtube.com/watch?v=dQw4w9WgXcQ']);
      expect(repository.submissions, isEmpty);
      expect(find.byType(VillagerContentDetailsScreen), findsOneWidget);
    },
  );

  testWidgets(
    'listing cards and preview fit a narrow screen with larger text',
    (tester) async {
      tester.view.physicalSize = const Size(320, 700);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 1.3;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final repository = FakeVillagerContentRepository();
      repository.items['local-businesses'] = [sample('local-businesses')];
      await openSection(tester, repository, 'local-businesses');
      expect(tester.takeException(), isNull);

      await tapVisible(tester, find.byKey(const Key('view-content-7')));
      await tapVisible(tester, find.byKey(const Key('edit-preview-content')));

      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('pending enterprises cannot open owner preview routes', (
    tester,
  ) async {
    await openContentWorkspace(tester, phone: '9000000001');
    for (final module in contentSections) {
      GoRouter.of(tester.element(find.byType(VillagerApprovalScreen))).goNamed(
        AppRoutes.villagerViewContent,
        pathParameters: {'module': module.id, 'contentId': '7'},
      );
      await tester.pumpAndSettle();
      expect(find.byType(VillagerApprovalScreen), findsOneWidget);
      expect(find.byType(VillagerContentDetailsScreen), findsNothing);
    }
    expect(tester.takeException(), isNull);
  });
}

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:setu/models/villager_content.dart';
import 'package:setu/models/villager_application.dart';
import 'package:setu/models/villager_registration.dart';
import 'package:setu/widgets/app_dropdown_field.dart';
import 'package:setu/navigator/app_routes.dart';
import 'package:setu/screens/villager_content/villager_content_editor_screen.dart';
import 'package:setu/screens/villager_content/villager_content_chooser_screen.dart';
import 'package:setu/screens/villager_content/villager_content_section_screen.dart';
import 'package:setu/screens/villager_content/listing_location_field.dart';
import 'package:setu/screens/villager_approval/villager_approval_screen.dart';

import 'helpers/content_test_helpers.dart';
import 'helpers/fake_villager_content_repository.dart';
import 'helpers/fake_villager_repository.dart';
import 'helpers/tourist_action_helpers.dart';

void main() {
  testWidgets('profiles without a state can still choose a listing location', (
    tester,
  ) async {
    final repository = await openContentWorkspace(
      tester,
      villagerRepository: FakeVillagerRepository(
        applications: [
          VillagerApplication(
            registration: const VillagerRegistration(
              firstName: 'Bina',
              phone: '9000000003',
            ),
            submittedAt: DateTime(2026, 12, 1),
            status: VillagerApprovalStatus.approved,
          ),
        ],
      ),
    );
    await openContentEditor(tester, 'events');
    expect(
      find.byWidgetPredicate(
        (widget) =>
            widget is AppDropdownField<String> && widget.label == 'State',
      ),
      findsOneWidget,
    );
    await fillContentFields(tester, 'events');
    await tapVisible(tester, find.byKey(const Key('submit-content')));
    expect(repository.submissions.single['state_id'], 21);
    expect(tester.takeException(), isNull);
  });

  for (final (size, textScale) in [
    (const Size(390, 844), 1.0),
    (const Size(320, 568), 2.0),
    (const Size(640, 360), 1.5),
  ]) {
    testWidgets(
      'listing chooser has a named greeting and a 3 by 2 grid on $size',
      (tester) async {
        await openContentWorkspace(tester);
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1;
        tester.platformDispatcher.textScaleFactorTestValue = textScale;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        final router = GoRouter.of(tester.element(find.byType(Scaffold).first));
        router.pushNamed(AppRoutes.villagerContentChooser);
        await tester.pumpAndSettle();

        expect(find.text('Welcome back, Bina'), findsOneWidget);
        final cards = [
          for (final module in contentSections)
            tester.getRect(
              find.ancestor(
                of: find.text(module.label),
                matching: find.byType(Card),
              ),
            ),
        ];
        expect(cards[0].top, cards[1].top);
        expect(cards[1].top, cards[2].top);
        expect(cards[3].top, cards[4].top);
        expect(cards[4].top, cards[5].top);
        expect(cards[0].right, lessThan(cards[1].left));
        expect(cards[1].right, lessThan(cards[2].left));
        expect(cards[0].bottom, lessThan(cards[3].top));
        expect(find.text('0 awaiting review\n0 approved'), findsNWidgets(6));
        expect(tester.takeException(), isNull);

        for (final module in contentSections) {
          await tapVisible(tester, find.text(module.label));
          expect(find.byType(VillagerContentEditorScreen), findsOneWidget);
          expect(
            tester
                .widget<VillagerContentEditorScreen>(
                  find.byType(VillagerContentEditorScreen),
                )
                .module,
            module.id,
          );
          router.pop();
          await tester.pumpAndSettle();
          expect(find.byType(VillagerContentChooserScreen), findsOneWidget);
          expect(tester.takeException(), isNull);
        }

        router.goNamed(AppRoutes.villagerListings);
        await tester.pumpAndSettle();
        expect(find.text('Welcome back, Bina'), findsOneWidget);
        expect(find.text('0 awaiting review\n0 approved'), findsNWidgets(6));
        for (final module in contentSections) {
          await tapVisible(tester, find.text(module.label));
          expect(
            tester
                .widget<VillagerContentSectionScreen>(
                  find.byType(VillagerContentSectionScreen),
                )
                .module,
            module.id,
          );
          expect(
            find.text('No ${module.label.toLowerCase()} yet.'),
            findsOneWidget,
          );
          router.pop();
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
        }
      },
    );
  }

  testWidgets('event editor contains no registration deadline', (tester) async {
    final repository = await openContentWorkspace(tester);
    await openContentEditor(tester, 'events');
    await fillContentFields(tester, 'events');
    expect(
      find.byKey(const Key('content-registration_closes_at')),
      findsNothing,
    );
    expect(find.textContaining('Registration closes'), findsNothing);
    await tapVisible(tester, find.byKey(const Key('submit-content')));
    expect(
      repository.submissions.single.containsKey('registration_closes_at'),
      isFalse,
    );
  });

  for (final module in contentSections) {
    testWidgets(
      '${module.label} uses its web fields and submits to its own section for review',
      (tester) async {
        final repository = await openContentWorkspace(tester);
        await openContentEditor(tester, module.id);
        expect(find.byType(VillagerContentEditorScreen), findsOneWidget);
        expect(
          find.byWidgetPredicate(
            (widget) =>
                widget is AppDropdownField<String> && widget.label == 'State',
          ),
          findsNothing,
        );
        expect(find.byKey(const Key('content-category_id')), findsNothing);
        if (['offerings', 'local-businesses'].contains(module.id)) {
          expect(find.byType(ListingLocationField), findsNothing);
        }
        if (module.id == 'accommodations') {
          expect(find.text('Taluka/Block'), findsOneWidget);
          expect(
            tester.getTopLeft(find.byKey(const Key('content-taluka_id'))).dy,
            lessThan(
              tester.getTopLeft(find.byKey(const Key('content-villages'))).dy,
            ),
          );
        }
        expect(find.text('Enterprises (optional)'), findsNothing);
        expect(find.byKey(const Key('listing-price')), findsNothing);
        expect(find.text('Photos (optional) · 0/10'), findsOneWidget);
        await fillContentFields(tester, module.id);
        await tapVisible(tester, find.byKey(const Key('submit-content')));
        expect(find.byType(VillagerContentSectionScreen), findsOneWidget);
        expect(find.text('Community experience'), findsOneWidget);
        expect(find.text('Pending review'), findsWidgets);
        final sent = repository.submissions.single;
        expect(sent['module'], module.id);
        expect(sent['state_id'], 21);
        expect(sent['district_id'], 42);
        expect(sent['youtube_video_urls'], isEmpty);
        expect(
          sent['village_ids'],
          module.id == 'accommodations' ? [] : [41, 42],
        );
        expect(sent.containsKey('villager_ids'), isFalse);
        expect(sent.containsKey('created_by'), isFalse);
        expect(sent.containsKey('status'), isFalse);
        expect(sent.containsKey('category_id'), isFalse);
        if (['offerings', 'local-businesses'].contains(module.id)) {
          expect(sent.containsKey('latitude'), isFalse);
          expect(sent.containsKey('longitude'), isFalse);
        }
        expect(
          repository.items[module.id]!.single.status,
          ContentStatus.pending,
        );
        expect(repository.items[module.id]!.single.photos, isEmpty);
        if (['offerings', 'local-businesses'].contains(module.id)) {
          expect(sent['offering_type_ids'], ['1', '2']);
          expect(sent.containsKey('offering_type_id'), isFalse);
        }
        if (module.id == 'accommodations') {
          expect(sent['contact_numbers'], ['9876543210', '9123456789']);
        }
        if (module.id == 'events') {
          expect(sent['time_mode'], 'dates');
          expect(sent.containsKey('from_month'), isFalse);
        }
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets(
    'event video links survive saving and editing and can all be removed',
    (tester) async {
      final repository = await openContentWorkspace(tester);
      await openContentEditor(tester, 'events');
      await fillContentFields(tester, 'events');
      await tapVisible(tester, find.byKey(const Key('add-youtube-link')));
      await tester.enterText(
        find.byKey(const Key('youtube-link-0')),
        'https://youtu.be/dQw4w9WgXcQ',
      );
      await tester.pumpAndSettle();
      await tapVisible(tester, find.byKey(const Key('add-youtube-link')));
      await tester.enterText(
        find.byKey(const Key('youtube-link-1')),
        'https://youtu.be/aqz-KE-bpKQ',
      );
      await tester.pumpAndSettle();
      await tapVisible(tester, find.byKey(const Key('submit-content')));
      expect(repository.submissions.single['youtube_video_urls'], [
        'https://youtu.be/dQw4w9WgXcQ',
        'https://youtu.be/aqz-KE-bpKQ',
      ]);
      await tapVisible(tester, find.text('Edit'));
      await tapVisible(tester, find.byTooltip('Remove video 1'));
      await tapVisible(tester, find.byTooltip('Remove video 1'));
      await tapVisible(tester, find.byKey(const Key('submit-content')));
      expect(repository.submissions.last['youtube_video_urls'], isEmpty);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'events can switch to months without sending hidden date fields',
    (tester) async {
      final repository = await openContentWorkspace(tester);
      await openContentEditor(tester, 'events');
      await fillContentFields(tester, 'events');
      await chooseContent(tester, 'time_mode', 'Months');
      expect(find.byKey(const Key('content-from_date')), findsNothing);
      await chooseContent(tester, 'from_month', 'January');
      await chooseContent(tester, 'to_month', 'February');
      await tapVisible(tester, find.byKey(const Key('submit-content')));
      final sent = repository.submissions.single;
      expect(sent['time_mode'], 'months');
      expect(sent['from_month'], '1');
      expect(sent['to_month'], '2');
      expect(sent.containsKey('from_date'), isFalse);
      expect(sent.containsKey('to_date'), isFalse);
    },
  );

  testWidgets('failed submission keeps the draft and can be retried', (
    tester,
  ) async {
    final repository = await openContentWorkspace(tester);
    repository.saver = (_, _, _) async => throw DioException(
      requestOptions: RequestOptions(),
      response: Response(
        requestOptions: RequestOptions(),
        statusCode: 422,
        data: {
          'errors': {
            'name': ['Please update the name.'],
          },
        },
      ),
    );
    await openContentEditor(tester, 'tours');
    await fillContentFields(tester, 'tours');
    await tapVisible(tester, find.byKey(const Key('submit-content')));
    expect(find.text('Please update the name.'), findsOneWidget);
    expect(find.text('Community experience'), findsOneWidget);
    expect(find.byType(VillagerContentEditorScreen), findsOneWidget);
    repository.saver = null;
    await tapVisible(tester, find.byKey(const Key('submit-content')));
    expect(find.byType(VillagerContentSectionScreen), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'deactivation and reactivation require review and preserve saved details',
    (tester) async {
      final repository = await openContentWorkspace(tester);
      await openContentEditor(tester, 'tours');
      await fillContentFields(tester, 'tours');
      await tapVisible(tester, find.byKey(const Key('submit-content')));
      await tapVisible(
        tester,
        find.byTooltip('More options for Community experience'),
      );
      await tapVisible(tester, find.text('Deactivate'));
      expect(find.text('Deactivate listing?'), findsOneWidget);
      await tapVisible(tester, find.widgetWithText(FilledButton, 'Deactivate'));
      expect(
        repository.items['tours']!.single.status,
        ContentStatus.deactivated,
      );
      await tapVisible(tester, find.text('Reactivate for review'));
      expect(find.byKey(const Key('content-category_id')), findsNothing);
      expect(find.text('Community experience'), findsOneWidget);
      await tapVisible(tester, find.byKey(const Key('submit-content')));
      expect(repository.items['tours']!.single.status, ContentStatus.pending);
      expect(repository.submissions.last['reactivate'], isTrue);
      expect(repository.submissions.last['version'], 2);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('leaving a changed content form asks before discarding', (
    tester,
  ) async {
    await openContentWorkspace(tester);
    await openContentEditor(tester, 'tours');
    await enterRequestField(tester, 'content-name', 'Unsaved experience');
    await tapVisible(tester, find.byTooltip('Back'));
    expect(find.text('Discard changes?'), findsOneWidget);
    await tapVisible(tester, find.text('Keep editing'));
    expect(find.text('Unsaved experience'), findsOneWidget);
    await tapVisible(tester, find.byTooltip('Back'));
    await tapVisible(tester, find.text('Discard'));
    expect(find.byType(VillagerContentEditorScreen), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('refresh keeps the draft and removes unavailable choices', (
    tester,
  ) async {
    final repository = await openContentWorkspace(tester);
    await openContentEditor(tester, 'tours');
    await fillContentFields(tester, 'tours');
    repository.optionsLoader = (_, module) async {
      final current = contentDefinition(module);
      return ContentFormDefinition(
        module: current.module,
        label: current.label,
        villageRequired: current.villageRequired,
        defaults: current.defaults,
        fields: [
          for (final field in current.fields)
            if (field.name == 'types')
              const ContentField(
                name: 'types',
                label: 'Type',
                kind: 'multi',
                required: true,
              )
            else
              field,
        ],
      );
    };
    await tapVisible(tester, find.text('Refresh choices'));
    expect(
      find.byWidgetPredicate(
        (widget) =>
            widget is AppDropdownField<String> && widget.label == 'State',
      ),
      findsNothing,
    );
    expect(find.text('Community experience'), findsOneWidget);
    await tapVisible(tester, find.byKey(const Key('submit-content')));
    expect(repository.submissions, isEmpty);
    expect(find.text('Choose at least one option.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('changing the module route loads its own form', (tester) async {
    await openContentWorkspace(tester);
    await openContentEditor(tester, 'tours');
    GoRouter.of(tester.element(find.byType(VillagerContentEditorScreen)))
        .goNamed(
          AppRoutes.villagerCreateContent,
          pathParameters: {'module': 'events'},
        );
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('content-time_mode')), findsOneWidget);
    expect(find.byKey(const Key('content-latitude')), findsNothing);
    expect(tester.takeException(), isNull);
  });

  for (final module in contentSections) {
    testWidgets('${module.label} fits a narrow screen with the keyboard open', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(320, 700);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await openContentWorkspace(tester);
      await openContentEditor(tester, module.id);
      await enterRequestField(tester, 'content-name', 'A village experience');
      tester.view.viewInsets = const FakeViewPadding(bottom: 260);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      tester.view.resetViewInsets();
      await tester.pumpAndSettle();
      await tapVisible(tester, find.byKey(const Key('submit-content')));
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('searchable choices fit landscape with the keyboard open', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(640, 360);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetViewInsets);
    await openContentWorkspace(tester);
    await openContentEditor(tester, 'tours');
    await tapVisible(tester, find.byKey(const Key('content-types')));
    await tester.enterText(
      find.byKey(const Key('content-choice-search')),
      'Craft',
    );
    tester.view.viewInsets = const FakeViewPadding(bottom: 180);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.scrollUntilVisible(
      find.widgetWithText(CheckboxListTile, 'Craft'),
      60,
      scrollable: find
          .descendant(
            of: find.byType(CustomScrollView).last,
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tapVisible(tester, find.widgetWithText(CheckboxListTile, 'Craft'));
    await tapVisible(tester, find.byKey(const Key('confirm-content-choices')));
    expect(tester.takeException(), isNull);
  });

  testWidgets('pending enterprises cannot open any content creation route', (
    tester,
  ) async {
    await openContentWorkspace(tester, phone: '9000000001');
    for (final module in contentSections) {
      final context = tester.element(find.byType(VillagerApprovalScreen));
      GoRouter.of(context).goNamed(
        AppRoutes.villagerCreateContent,
        pathParameters: {'module': module.id},
      );
      await tester.pumpAndSettle();
      expect(find.byType(VillagerApprovalScreen), findsOneWidget);
      expect(find.byType(VillagerContentEditorScreen), findsNothing);
    }
    expect(tester.takeException(), isNull);
  });
}

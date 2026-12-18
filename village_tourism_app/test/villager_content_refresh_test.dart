import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:setu/models/villager_content.dart';
import 'package:setu/models/villager_listing.dart';
import 'package:setu/navigator/app_routes.dart';
import 'package:setu/providers/villager_workspace_provider.dart';
import 'package:setu/screens/villager_content/content_record_card.dart';
import 'package:setu/screens/villager_requests/villager_requests_screen.dart';
import 'package:setu/screens/villager_workspace/widgets/workspace_listing_card.dart';
import 'package:setu/screens/villager_workspace/widgets/workspace_stats.dart';
import 'package:setu/theme/app_theme.dart';
import 'package:setu/theme/heritage_theme.dart';

import 'helpers/content_test_helpers.dart';
import 'helpers/fake_villager_content_repository.dart';
import 'helpers/tourist_action_helpers.dart';

VillagerContentRecord record(String module, ContentStatus status) =>
    VillagerContentRecord(
      id: 1,
      module: module,
      name: 'Village experience',
      status: status,
      version: 1,
      updatedAt: DateTime(2026, 12, 9),
      values: const {},
    );

void main() {
  testWidgets('zero-count Jharkhand summary cards are white and tappable', (
    tester,
  ) async {
    final selected = <String>[];
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightFor(JharkhandColors.primary),
        home: HeritageIdentity(
          region: HeritageRegion.jharkhand,
          child: Scaffold(
            body: WorkspaceStats(
              values: const {
                'Approved listings': 0,
                'Awaiting review': 0,
                'New enquiries': 0,
              },
              onSelected: selected.add,
            ),
          ),
        ),
      ),
    );
    for (final label in [
      'Approved listings',
      'Awaiting review',
      'New enquiries',
    ]) {
      final card = find
          .ancestor(of: find.text(label), matching: find.byType(Material))
          .first;
      expect(tester.widget<Material>(card).color, Colors.white);
      await tester.tap(find.text(label));
    }
    expect(selected, ['Approved listings', 'Awaiting review', 'New enquiries']);
  });

  testWidgets('summary cards open matching statuses and the enquiry inbox', (
    tester,
  ) async {
    final repository = FakeVillagerContentRepository();
    repository.items['tours'] = [
      for (final status in [ContentStatus.approved, ContentStatus.pending])
        VillagerContentRecord(
          id: status.index + 1,
          module: 'tours',
          name: '${status.label} tour',
          status: status,
          version: 1,
          updatedAt: DateTime(2026, 12, 9),
          values: const {},
        ),
    ];
    await openContentWorkspace(tester, repository: repository);
    final context = tester.element(find.byType(WorkspaceStats));
    final router = GoRouter.of(context);
    final workspace = context.read<VillagerWorkspaceProvider>();
    for (final (label, status, legacyStatus) in [
      (
        'Approved listings',
        ContentStatus.approved,
        ListingApprovalStatus.approved,
      ),
      ('Awaiting review', ContentStatus.pending, ListingApprovalStatus.pending),
    ]) {
      await tapVisible(tester, find.text(label));
      expect(
        router.routeInformationProvider.value.uri.queryParameters['status'],
        status.name,
      );
      final earlierListings = tester.widgetList<WorkspaceListingCard>(
        find.byType(WorkspaceListingCard),
      );
      expect(
        earlierListings.length,
        workspace.listings.where((item) => item.status == legacyStatus).length,
      );
      expect(
        earlierListings.every((card) => card.item.status == legacyStatus),
        isTrue,
      );
      await tapVisible(tester, find.text('Tours'));
      expect(
        tester
            .widget<ChoiceChip>(find.byKey(ValueKey('filter-${status.name}')))
            .selected,
        isTrue,
      );
      final records = tester.widgetList<ContentRecordCard>(
        find.byType(ContentRecordCard),
      );
      expect(records, hasLength(1));
      expect(records.single.record.status, status);
      await tapVisible(tester, find.byKey(const ValueKey('filter-all')));
      expect(find.byType(ContentRecordCard), findsNWidgets(2));
      router.pop();
      await tester.pumpAndSettle();
      await tapVisible(tester, find.widgetWithText(TextButton, 'View all'));
      expect(
        router.routeInformationProvider.value.uri.queryParameters,
        isEmpty,
      );
      expect(
        find.byType(WorkspaceListingCard),
        findsNWidgets(workspace.listings.length),
      );
      router.goNamed(AppRoutes.villagerWorkspace);
      await tester.pumpAndSettle();
    }
    await tapVisible(tester, find.text('New enquiries'));
    expect(find.byType(VillagerRequestsScreen), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'pulling Listings refresh updates approval counts for all six modules',
    (tester) async {
      final repository = FakeVillagerContentRepository();
      for (final module in contentSections) {
        repository.items[module.id] = [
          record(module.id, ContentStatus.pending),
        ];
      }
      await openContentWorkspace(tester, repository: repository);
      GoRouter.of(tester.element(find.byType(Scaffold).first))
          .goNamed(AppRoutes.villagerListings);
      await tester.pumpAndSettle();
      expect(find.text('1 awaiting review\n0 approved'), findsNWidgets(6));

      for (final module in contentSections) {
        repository.items[module.id] = [
          record(module.id, ContentStatus.approved),
        ];
      }
      final requestsBefore = repository.calls
          .where((call) => call.startsWith('modules:'))
          .length;
      await tester.drag(
        find.byType(SingleChildScrollView).first,
        const Offset(0, 500),
      );
      await tester.pumpAndSettle();

      expect(find.text('0 awaiting review\n1 approved'), findsNWidgets(6));
      expect(find.text('1 awaiting review\n0 approved'), findsNothing);
      expect(
        repository.calls.where((call) => call.startsWith('modules:')).length,
        requestsBefore + 1,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'pulling Overview refresh updates its approved and pending totals',
    (tester) async {
      final repository = FakeVillagerContentRepository();
      repository.items['tours'] = [record('tours', ContentStatus.pending)];
      await openContentWorkspace(tester, repository: repository);
      final before = tester
          .widget<WorkspaceStats>(find.byType(WorkspaceStats))
          .values;

      repository.items['tours'] = [record('tours', ContentStatus.approved)];
      await tester.drag(
        find.byType(SingleChildScrollView).first,
        const Offset(0, 500),
      );
      await tester.pumpAndSettle();

      final after = tester
          .widget<WorkspaceStats>(find.byType(WorkspaceStats))
          .values;
      expect(after['Approved listings'], before['Approved listings']! + 1);
      expect(after['Awaiting review'], before['Awaiting review']! - 1);
      expect(tester.takeException(), isNull);
    },
  );
}

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:setu/models/villager_content.dart';
import 'package:setu/navigator/app_routes.dart';
import 'package:setu/screens/villager_workspace/widgets/workspace_stats.dart';

import 'helpers/content_test_helpers.dart';
import 'helpers/fake_villager_content_repository.dart';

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
      expect(find.text('1 awaiting review, 0 approved'), findsNWidgets(6));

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

      expect(find.text('0 awaiting review, 1 approved'), findsNWidgets(6));
      expect(find.text('1 awaiting review, 0 approved'), findsNothing);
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

import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:setu/models/villager_content.dart';
import 'package:setu/providers/villager_content_provider.dart';

import 'helpers/fake_villager_repository.dart';
import 'helpers/fake_villager_content_repository.dart';

import 'package:setu/data/demo_villager_accounts.dart';

void main() {
  test(
    'late module and save responses cannot restore content after signing out',
    () async {
      final session = testVillagerProvider(
        initialApplications: demoVillagerApplications,
      );
      addTearDown(session.dispose);
      await session.requestCode('9000000003');
      await session.verifyCode('123456');
      final repository = FakeVillagerContentRepository();
      final modules = Completer<List<ContentSection>>();
      repository.modulesLoader = (_) => modules.future;
      final provider = VillagerContentProvider(session, repository);
      addTearDown(provider.dispose);
      final result = Completer<VillagerContentRecord>();
      repository.saver = (_, _, _) => result.future;
      final saving = provider.save('tours', {'name': 'Craft walk'});
      final check = expectLater(saving, throwsStateError);
      session.signOut();
      modules.complete(contentSections);
      result.complete(
        VillagerContentRecord(
          id: 7,
          module: 'tours',
          name: 'Craft walk',
          status: ContentStatus.pending,
          version: 1,
          values: const {},
          updatedAt: DateTime(2026, 12, 7),
        ),
      );
      await check;
      expect(provider.modules, isEmpty);
      expect(provider.canManage, isFalse);
      expect(session.hasVerifiedPhone, isFalse);
    },
  );

  test(
    'network failure retains login and retry recovers dynamic sections',
    () async {
      final session = testVillagerProvider(
        initialApplications: demoVillagerApplications,
      );
      addTearDown(session.dispose);
      final repository = FakeVillagerContentRepository();
      repository.modulesLoader = (_) async =>
          throw DioException(requestOptions: RequestOptions());
      final provider = VillagerContentProvider(session, repository);
      addTearDown(provider.dispose);
      await session.requestCode('9000000003');
      await session.verifyCode('123456');
      await Future<void>.delayed(Duration.zero);
      expect(provider.error, contains('Could not connect'));
      expect(session.hasVerifiedPhone, isTrue);
      repository.modulesLoader = null;
      await provider.loadModules();
      expect(provider.modules, hasLength(6));
      expect(provider.error, isNull);
    },
  );

  test('expired authentication clears the session instead of exposing saved content', () async {
    final session = testVillagerProvider(
      initialApplications: demoVillagerApplications,
    );
    addTearDown(session.dispose);
    final repository = FakeVillagerContentRepository();
    repository.modulesLoader = (_) async => throw DioException(
      requestOptions: RequestOptions(),
      response: Response(requestOptions: RequestOptions(), statusCode: 401),
    );
    final provider = VillagerContentProvider(session, repository);
    addTearDown(provider.dispose);
    await session.requestCode('9000000003');
    await session.verifyCode('123456');
    await Future<void>.delayed(Duration.zero);
    expect(session.hasVerifiedPhone, isFalse);
    expect(provider.modules, isEmpty);
  });
}

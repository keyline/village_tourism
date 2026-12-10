import 'helpers/fake_tourist_catalog_repository.dart';
import 'helpers/fake_tourist_repository.dart';
import 'helpers/fake_villager_content_repository.dart';

import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:setu/app.dart';
import 'package:setu/screens/villager_workspace/villager_dashboard_screen.dart';
import 'package:setu/screens/villager_approval/villager_approval_screen.dart';
import 'package:setu/screens/villager_registration/villager_registration_screen.dart';
import 'package:setu/models/villager_application.dart';
import 'package:setu/models/villager_registration.dart';
import 'package:setu/models/villager_auth.dart';
import 'package:setu/providers/app_session_provider.dart';
import 'package:setu/providers/villager_onboarding_provider.dart';
import 'package:setu/service/villager_session_store.dart';
import 'package:setu/widgets/villager_session_restore.dart';

import 'helpers/fake_villager_repository.dart';
import 'helpers/fake_location_repository.dart';
import 'helpers/fake_listing_repository.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late FakeVillagerRepository repository;
  late VillagerSessionStore store;

  setUp(() {
    repository = FakeVillagerRepository();
    store = VillagerSessionStore();
  });

  VillagerOnboardingProvider createSession() {
    final session = VillagerOnboardingProvider(
      repository: repository,
      sessionStore: store,
    );
    addTearDown(session.dispose);
    return session;
  }

  Future<void> signIn(
    VillagerOnboardingProvider session, [
    String phone = '9000000003',
  ]) async {
    await session.requestCode(phone);
    expect(await session.verifyCode('123456'), isNull);
  }

  test('secure token restores the villager role and the latest server approval after restarting', () async {
    final original = createSession();
    await signIn(original, '9000000001');
    expect(await store.readToken(), '9000000001');
    final pending = repository.applications['9000000001']!;
    repository.applications['9000000001'] = VillagerApplication(
      registration: pending.registration,
      submittedAt: pending.submittedAt,
      status: VillagerApprovalStatus.approved,
    );
    final restarted = createSession();
    final tourist = testTouristProvider();
    final appSession = AppSessionProvider(tourist, restarted);
    addTearDown(tourist.dispose);
    addTearDown(appSession.dispose);
    await restarted.restoreSession();
    expect(appSession.isVillager, isTrue);
    expect(restarted.verifiedPhone, '9000000001');
    expect(restarted.isApproved, isTrue);
    expect(restarted.accessToken, '9000000001');
    expect(await const FlutterSecureStorage().readAll(), {
      VillagerSessionStore.tokenKey: '9000000001',
    });
  });

  test('logout clears secure storage and restart stays signed out', () async {
    final session = createSession();
    await signIn(session);
    session.signOut();
    expect(await store.readToken(), isNull);
    final restarted = createSession();
    await restarted.restoreSession();
    expect(restarted.hasVerifiedPhone, isFalse);
    expect(repository.revokedTokens, contains('9000000003'));
  });

  for (final status in [401, 403]) {
    test(
      'server $status removes a saved token instead of restoring an unavailable account',
      () async {
        await store.writeToken('9000000003');
        repository.sessionLoader = (_) async => throw DioException(
          requestOptions: RequestOptions(),
          response: Response(
            requestOptions: RequestOptions(),
            statusCode: status,
          ),
        );
        final restarted = createSession();
        await restarted.restoreSession();
        expect(restarted.hasVerifiedPhone, isFalse);
        expect(restarted.restoreError, isNull);
        expect(await store.readToken(), isNull);
      },
    );
  }

  test(
    'connection failure retains the token and retry restores the account',
    () async {
      await store.writeToken('9000000003');
      repository.sessionLoader = (_) async =>
          throw DioException(requestOptions: RequestOptions());
      final session = createSession();
      await session.restoreSession();
      expect(session.restoreError, contains('connection'));
      expect(session.hasVerifiedPhone, isFalse);
      expect(await store.readToken(), '9000000003');
      repository.sessionLoader = null;
      await session.restoreSession();
      expect(session.isApproved, isTrue);
      expect(session.restoreError, isNull);
    },
  );

  test('a late restore cannot sign back in after logout', () async {
    await store.writeToken('9000000003');
    final loaded = Completer<VillagerSession>();
    final started = Completer<void>();
    repository.sessionLoader = (_) {
      started.complete();
      return loaded.future;
    };
    final session = createSession();
    final restoring = session.restoreSession();
    await started.future;
    session.signOut();
    loaded.complete(const VillagerSession(phone: '9000000003'));
    await restoring;
    expect(session.hasVerifiedPhone, isFalse);
    expect(await store.readToken(), isNull);
  });

  test(
    'logout queued during a token write cannot leave a saved login',
    () async {
      final storage = DelayedStorage();
      store = VillagerSessionStore(storage: storage);
      final session = createSession();
      await session.requestCode('9000000003');
      final verification = session.verifyCode('123456');
      await storage.started.future;
      session.signOut();
      storage.release.complete();
      expect(await verification, isNotNull);
      expect(await store.readToken(), isNull);
      expect(session.hasVerifiedPhone, isFalse);
      expect(repository.revokedTokens, contains('9000000003'));
    },
  );

  test(
    'a storage error prevents a login that would disappear on restart',
    () async {
      store = VillagerSessionStore(storage: FailingStorage());
      final session = createSession();
      await session.requestCode('9000000003');
      expect(await session.verifyCode('123456'), isNotNull);
      expect(session.hasVerifiedPhone, isFalse);
      expect(repository.revokedTokens, contains('9000000003'));
    },
  );

  test(
    'abandoning verification during a save removes that saved token',
    () async {
      final storage = DelayedStorage();
      store = VillagerSessionStore(storage: storage);
      final session = VillagerOnboardingProvider(
        repository: repository,
        sessionStore: store,
      );
      await session.requestCode('9000000003');
      final verification = session.verifyCode('123456');
      await storage.started.future;
      session.dispose();
      storage.release.complete();
      expect(await verification, isNotNull);
      expect(await store.readToken(), isNull);
      expect(repository.revokedTokens, contains('9000000003'));
    },
  );

  test('cleaning an old response preserves a newer account token', () async {
    await store.writeToken('new-account');
    await store.clearIfMatches('old-account');
    expect(await store.readToken(), 'new-account');
  });

  test('retry after a failed logout deletion clears storage instead of restoring the old login', () async {
    final storage = FailingDeleteStorage();
    store = VillagerSessionStore(storage: storage);
    final session = createSession();
    await signIn(session);
    final failure = Completer<void>();
    session.addListener(() {
      if (session.restoreError != null && !failure.isCompleted) {
        failure.complete();
      }
    });
    session.signOut();
    await failure.future;
    expect(await store.readToken(), '9000000003');
    expect(session.restoreError, contains('clear'));
    var fetches = 0;
    repository.sessionLoader = (_) async {
      fetches++;
      return const VillagerSession(phone: '9000000003');
    };
    storage.fail = false;
    await session.restoreSession();
    expect(fetches, 0);
    expect(session.hasVerifiedPhone, isFalse);
    expect(session.restoreError, isNull);
    expect(await store.readToken(), isNull);
  });

  for (final (phone, screen) in [
    ('9000000001', VillagerApprovalScreen),
    ('9000000002', VillagerApprovalScreen),
    ('9000000003', VillagerDashboardScreen),
    ('9876543210', VillagerRegistrationScreen),
  ]) {
    testWidgets(
      'app opens the correct villager screen after restoring $phone',
      (tester) async {
        FlutterSecureStorage.setMockInitialValues({
          VillagerSessionStore.tokenKey: phone,
        });
        await tester.pumpWidget(
          TourismApp(
            catalogRepository: FakeTouristCatalogRepository(),
            touristRepository: FakeTouristRepository(),
            contentRepository: FakeVillagerContentRepository(),
            villagerRepository: repository,
            locationRepository: FakeLocationRepository(),
            listingRepository: FakeListingRepository(),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.byType(screen), findsOneWidget);
        expect(find.text('Welcome, traveller'), findsNothing);
        expect(tester.takeException(), isNull);
      },
    );
  }

  for (final status in [
    VillagerApprovalStatus.pending,
    VillagerApprovalStatus.approved,
  ]) {
    testWidgets('saved login restores a $status account without a village', (
      tester,
    ) async {
      repository.applications['9876543210'] = VillagerApplication(
        registration: const VillagerRegistration(
          firstName: 'Sita',
          phone: '9876543210',
          email: 'sita@example.test',
        ),
        submittedAt: DateTime(2026, 12, 7),
        status: status,
      );
      FlutterSecureStorage.setMockInitialValues({
        VillagerSessionStore.tokenKey: '9876543210',
      });
      await tester.pumpWidget(
        TourismApp(
          catalogRepository: FakeTouristCatalogRepository(),
          touristRepository: FakeTouristRepository(),
          contentRepository: FakeVillagerContentRepository(),
          villagerRepository: repository,
          locationRepository: FakeLocationRepository(),
          listingRepository: FakeListingRepository(),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        find.byType(
          status == VillagerApprovalStatus.approved
              ? VillagerDashboardScreen
              : VillagerApprovalScreen,
        ),
        findsOneWidget,
      );
      expect(find.textContaining('Location not added'), findsOneWidget);
      expect(find.text('Welcome, traveller'), findsNothing);
      expect(await tester.runAsync(store.readToken), '9876543210');
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets(
    'restoration hides the guest page and offers retry without losing the token',
    (tester) async {
      store = VillagerSessionStore();
      await store.writeToken('9000000003');
      final loaded = Completer<VillagerSession>();
      repository.sessionLoader = (_) => loaded.future;
      final session = createSession();
      final restoring = session.restoreSession();
      await tester.pumpWidget(
        ChangeNotifierProvider.value(
          value: session,
          child: const MaterialApp(
            home: VillagerSessionRestore(child: Text('Guest page')),
          ),
        ),
      );
      expect(find.text('Restoring your login...'), findsOneWidget);
      expect(find.text('Guest page'), findsNothing);
      loaded.completeError(DioException(requestOptions: RequestOptions()));
      await restoring;
      await tester.pumpAndSettle();
      expect(find.text('Try again'), findsOneWidget);
      expect(find.text('Guest page'), findsNothing);
      repository.sessionLoader = null;
      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();
      expect(session.isApproved, isTrue);
      expect(find.text('Guest page'), findsOneWidget);
    },
  );
}

class DelayedStorage extends FlutterSecureStorage {
  final started = Completer<void>();
  final release = Completer<void>();

  @override
  Future<void> write({
    required String key,
    required String? value,
    AppleOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    AppleOptions? mOptions,
    WindowsOptions? wOptions,
  }) async {
    started.complete();
    await release.future;
    await super.write(key: key, value: value);
  }
}

class FailingStorage extends FlutterSecureStorage {
  @override
  Future<void> write({
    required String key,
    required String? value,
    AppleOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    AppleOptions? mOptions,
    WindowsOptions? wOptions,
  }) async {
    throw StateError('Storage unavailable');
  }
}

class FailingDeleteStorage extends FlutterSecureStorage {
  bool fail = true;

  @override
  Future<void> delete({
    required String key,
    AppleOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    AppleOptions? mOptions,
    WindowsOptions? wOptions,
  }) async {
    if (fail) throw StateError('Storage unavailable');
    await super.delete(key: key);
  }
}

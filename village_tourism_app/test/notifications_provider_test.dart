import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:setu/data/notification_repository.dart';
import 'package:setu/providers/app_session_provider.dart';
import 'package:setu/providers/notifications_provider.dart';
import 'package:setu/providers/tourist_session_provider.dart';
import 'package:setu/providers/villager_onboarding_provider.dart';

import 'helpers/fake_notification_repository.dart';
import 'helpers/fake_tourist_repository.dart';
import 'helpers/fake_villager_repository.dart';

({
  NotificationsProvider provider,
  AppSessionProvider session,
  TouristSessionProvider tourist,
  VillagerOnboardingProvider villager,
  FakeNotificationRepository repository,
})
notificationStore({
  Stream<void>? pushUpdates,
  Future<void> Function()? requestPushPermission,
}) {
  final tourists = FakeTouristRepository();
  final tourist = testTouristProvider(repository: tourists);
  final villager = testVillagerProvider();
  final session = AppSessionProvider(tourist, villager);
  final repository = FakeNotificationRepository(
    identity: (token) => tourists.tokens[token] ?? token,
  );
  final provider = NotificationsProvider(
    session,
    repository,
    pushUpdates: pushUpdates,
    requestPushPermission: requestPushPermission,
  );
  addTearDown(() {
    provider.dispose();
    session.dispose();
    tourist.dispose();
    villager.dispose();
  });
  return (
    provider: provider,
    session: session,
    tourist: tourist,
    villager: villager,
    repository: repository,
  );
}

Future<void> signIn(
  TouristSessionProvider tourist, [
  String email = 'mira@example.com',
]) async {
  await tourist.requestCode(email);
  await tourist.verifyCode('123456');
  await Future<void>.delayed(Duration.zero);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'push updates reload the authenticated inbox and stop after logout',
    () async {
      final updates = StreamController<void>();
      addTearDown(updates.close);
      final store = notificationStore(pushUpdates: updates.stream);
      updates.add(null);
      await Future<void>.delayed(Duration.zero);
      expect(store.repository.requests, isEmpty);

      await signIn(store.tourist);
      final requests = store.repository.requests.length;
      store.repository.records['tourist:mira@example.com'] = [
        notificationFixture(),
      ];
      updates.add(null);
      await Future<void>.delayed(Duration.zero);
      expect(store.repository.requests.length, requests + 1);
      expect(store.provider.items.single.title, 'Reply received');

      store.session.signOut();
      updates.add(null);
      await Future<void>.delayed(Duration.zero);
      expect(store.repository.requests.length, requests + 1);
      expect(store.provider.items, isEmpty);
    },
  );

  test('push permissions are requested only for a signed-in account', () async {
    var requests = 0;
    final store = notificationStore(
      requestPushPermission: () async => requests++,
    );
    await store.provider.requestPushPermission();
    expect(requests, 0);
    await signIn(store.tourist);
    await store.provider.requestPushPermission();
    expect(requests, 1);
    store.session.signOut();
    await store.provider.requestPushPermission();
    expect(requests, 1);
  });

  test('disposing the inbox removes its push listener', () async {
    final updates = StreamController<void>();
    addTearDown(updates.close);
    final store = notificationStore();
    final feed = NotificationsProvider(
      store.session,
      store.repository,
      pushUpdates: updates.stream,
    );
    expect(updates.hasListener, isTrue);
    feed.dispose();
    expect(updates.hasListener, isFalse);
    updates.add(null);
    await Future<void>.delayed(Duration.zero);
    expect(store.repository.requests, isEmpty);
  });

  test('push stream failures preserve the existing inbox', () async {
    final updates = StreamController<void>();
    addTearDown(updates.close);
    final store = notificationStore(pushUpdates: updates.stream);
    store.repository.records['tourist:mira@example.com'] = [
      notificationFixture(),
    ];
    await signIn(store.tourist);
    updates.addError(StateError('Push stream failed'));
    await Future<void>.delayed(Duration.zero);
    expect(store.provider.items, hasLength(1));
    expect(store.provider.error, isNull);
  });

  test('pagination uses the full unread count and server reads survive a new provider', () async {
    final store = notificationStore();
    store.repository.records['tourist:mira@example.com'] = List.generate(
      23,
      (i) => notificationFixture(id: i + 1),
    );
    await signIn(store.tourist);
    expect(store.provider.items, hasLength(20));
    expect(store.provider.unreadCount, 23);
    expect(store.provider.hasMore, isTrue);
    await store.provider.load();
    expect(store.provider.items, hasLength(23));
    expect(await store.provider.markRead(store.provider.items.first), isTrue);
    expect(store.provider.unreadCount, 22);
    final restored = NotificationsProvider(store.session, store.repository);
    addTearDown(restored.dispose);
    await Future<void>.delayed(Duration.zero);
    expect(restored.items.first.isRead, isTrue);
    expect(restored.unreadCount, 22);
    await store.provider.markAllRead();
    expect(store.provider.unreadCount, 0);
    expect(store.provider.items.every((item) => item.isRead), isTrue);
    await restored.load(refresh: true);
    expect(restored.unreadCount, 0);
  });

  test('failed reads stay unread and can be retried', () async {
    final store = notificationStore();
    store.repository.records['tourist:mira@example.com'] = [
      notificationFixture(),
    ];
    await signIn(store.tourist);
    store.repository.reader = (_, _, _) async => throw StateError('Offline');
    expect(await store.provider.markRead(store.provider.items.single), isFalse);
    expect(store.provider.error, isNotNull);
    expect(store.provider.unreadCount, 1);
    expect(store.provider.items.single.isRead, isFalse);
    store.repository.reader = null;
    expect(await store.provider.markRead(store.provider.items.single), isTrue);
    expect(store.provider.error, isNull);
    expect(store.provider.items.single.isRead, isTrue);
    store.repository.allReader = (_, _) async => throw StateError('Offline');
    expect(await store.provider.markAllRead(), isFalse);
    expect(store.provider.error, isNotNull);
    store.repository.allReader = null;
    expect(await store.provider.markAllRead(), isTrue);
  });

  test('late fetches and reads cannot leak across account switches', () async {
    final store = notificationStore();
    store.repository.records['tourist:mira@example.com'] = [
      notificationFixture(),
    ];
    await signIn(store.tourist);
    final old = store.provider.items.single;
    final lateRead = Completer<NotificationRead>();
    store.repository.reader = (_, _, _) => lateRead.future;
    final reading = store.provider.markRead(old);
    store.session.signOut();
    await signIn(store.tourist, 'other@example.com');
    lateRead.complete((item: old.asRead(DateTime.now()), unreadCount: 0));
    expect(await reading, isFalse);
    expect(store.provider.items, isEmpty);
    expect(store.provider.unreadCount, 0);
    final late = Completer<NotificationPage>();
    store.repository.loader = (_, _, _, _) => late.future;
    final loading = store.provider.load(refresh: true);
    store.session.signOut();
    late.complete((
      items: [old],
      page: 1,
      lastPage: 1,
      total: 1,
      unreadCount: 1,
    ));
    await loading;
    expect(store.provider.account, isEmpty);
    expect(store.provider.items, isEmpty);
  });

  test(
    'new refresh wins and pending GET cannot revert a successful read',
    () async {
      final store = notificationStore();
      store.repository.records['tourist:mira@example.com'] = [
        notificationFixture(),
      ];
      await signIn(store.tourist);
      final old = store.provider.items.single;
      final late = Completer<NotificationPage>();
      store.repository.loader = (_, _, _, _) => late.future;
      final pending = store.provider.load(refresh: true);
      await store.provider.markRead(old);
      late.complete((
        items: [old],
        page: 1,
        lastPage: 1,
        total: 1,
        unreadCount: 1,
      ));
      await pending;
      expect(store.provider.items.single.isRead, isTrue);
      expect(store.provider.unreadCount, 0);
      expect(store.provider.isLoading, isFalse);
      store.repository.loader = null;
      await store.provider.load(refresh: true);
      expect(store.provider.items.single.isRead, isTrue);
    },
  );

  test('unread filtering refetches page offsets after marking read', () async {
    final store = notificationStore();
    store.repository.records['tourist:mira@example.com'] = List.generate(
      22,
      (i) => notificationFixture(id: i + 1),
    );
    await signIn(store.tourist);
    await store.provider.filterUnread(true);
    expect(store.repository.requests.last.unread, isTrue);
    await store.provider.markRead(store.provider.items.first);
    await Future<void>.delayed(Duration.zero);
    expect(store.provider.items, hasLength(20));
    expect(store.provider.items.every((item) => !item.isRead), isTrue);
    await store.provider.load();
    expect(store.provider.items, hasLength(21));
    await store.provider.markAllRead();
    await Future<void>.delayed(Duration.zero);
    expect(store.provider.items, isEmpty);
    expect(store.provider.unreadCount, 0);
  });

  test('pending enterprises can load reviews; expired authorization clears private data', () async {
    final store = notificationStore();
    store.repository.records['villager:9000000001'] = [
      notificationFixture(host: true),
    ];
    await store.villager.requestCode('9000000001');
    await store.villager.verifyCode('123456');
    await Future<void>.delayed(Duration.zero);
    expect(store.villager.isApproved, isFalse);
    expect(store.provider.items, hasLength(1));
    expect(store.repository.requests.last.host, isTrue);
    store.repository.loader = (_, _, _, _) async => throw DioException(
      requestOptions: RequestOptions(),
      response: Response(requestOptions: RequestOptions(), statusCode: 401),
    );
    await store.provider.load(refresh: true);
    expect(store.provider.account, isEmpty);
    expect(store.provider.items, isEmpty);
    expect(store.provider.unreadCount, 0);
  });

  testWidgets(
    'notifications do not poll; returning to the app refreshes once',
    (tester) async {
      final store = notificationStore();
      await store.tourist.requestCode('mira@example.com');
      await store.tourist.verifyCode('123456');
      await tester.pump();
      final requests = store.repository.requests.length;
      await tester.pump(const Duration(minutes: 2));
      expect(store.repository.requests.length, requests);
      store.provider.didChangeAppLifecycleState(AppLifecycleState.resumed);
      await tester.pump();
      expect(store.repository.requests.length, requests + 1);
    },
  );
}

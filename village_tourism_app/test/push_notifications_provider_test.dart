import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:setu/data/push_device_repository.dart';
import 'package:setu/data/demo_villager_accounts.dart';
import 'package:setu/providers/app_session_provider.dart';
import 'package:setu/providers/push_notifications_provider.dart';
import 'package:setu/providers/tourist_session_provider.dart';
import 'package:setu/providers/villager_onboarding_provider.dart';
import 'package:setu/service/push_messaging.dart';

import 'helpers/fake_notification_repository.dart';
import 'helpers/fake_tourist_repository.dart';
import 'helpers/fake_villager_repository.dart';

const binding = '00000000-0000-4000-8000-000000000099';
const otherBinding = '00000000-0000-4000-8000-000000000098';
const fid = 'abcdefghijklmnopqrstuv';

ForegroundPushMessage foregroundMessage({String accountBinding = binding}) => (
  title: 'Reply received',
  body: 'Village craft trail: Please arrive at 10 am.',
  data: {
    'notification_id': notificationFixture().id,
    'binding_id': accountBinding,
  },
);

class FakeMessaging implements PushMessaging {
  final ids = StreamController<String>.broadcast(sync: true);
  final opens = StreamController<Map<String, dynamic>>.broadcast(sync: true);
  final foreground = StreamController<ForegroundPushMessage>.broadcast(
    sync: true,
  );
  final shown = <ForegroundPushMessage>[];
  int clearCalls = 0;
  String devicePlatform = 'android';
  Future<void> Function()? display;
  Map<String, dynamic>? initial;
  bool allowed = true;
  int registerCalls = 0;
  int unregisterCalls = 0;

  @override
  Stream<String> get registrations => ids.stream;
  @override
  Stream<Map<String, dynamic>> get openedMessages => opens.stream;
  @override
  String get platform => devicePlatform;
  @override
  Stream<ForegroundPushMessage> get foregroundMessages => foreground.stream;
  @override
  Future<void> showForeground(ForegroundPushMessage message) async {
    await display?.call();
    shown.add(message);
  }

  @override
  Future<void> clearForeground() async => clearCalls++;
  @override
  Future<Map<String, dynamic>?> initialMessage() async => initial;
  @override
  Future<bool> register() async {
    registerCalls++;
    if (allowed) ids.add(fid);
    return allowed;
  }

  @override
  Future<void> unregister() async => unregisterCalls++;
}

class FakeDevices extends PushDeviceRepository {
  final registrations = <({String token, bool host, String fid, String key})>[];
  final removals = <String>[];
  Future<String?> Function(String)? loader;

  @override
  Future<String?> register(
    String token, {
    required bool host,
    required String installationKey,
    required String fid,
    required String platform,
  }) async {
    registrations.add((
      token: token,
      host: host,
      fid: fid,
      key: installationKey,
    ));
    return loader == null ? binding : await loader!(token);
  }

  @override
  Future<void> remove(
    String token, {
    required bool host,
    required String installationKey,
  }) async => removals.add(token);
}

Future<void> settlePush() async {
  for (var i = 0; i < 12; i++) {
    await Future<void>.delayed(Duration.zero);
  }
}

Future<void> login(
  TouristSessionProvider tourist, [
  String email = 'mira@example.com',
]) async {
  expect(await tourist.requestCode(email), isNull);
  expect(await tourist.verifyCode('123456'), isNull);
  await settlePush();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  ({
    PushNotificationsProvider push,
    AppSessionProvider session,
    TouristSessionProvider tourist,
    VillagerOnboardingProvider villager,
    FakeMessaging messaging,
    FakeDevices devices,
    FakeNotificationRepository notifications,
  })
  store({
    Map<String, dynamic>? initial,
    Future<void> Function()? requestPermission,
    FakeVillagerRepository? villagerRepository,
  }) {
    final tourist = testTouristProvider();
    final villager = testVillagerProvider(repository: villagerRepository);
    final session = AppSessionProvider(tourist, villager);
    final devices = FakeDevices();
    final messaging = FakeMessaging()..initial = initial;
    final notifications = FakeNotificationRepository();
    final push = PushNotificationsProvider(
      session,
      devices,
      notifications,
      messaging: messaging,
      requestPermission: requestPermission,
    );
    addTearDown(() async {
      push.dispose();
      expect(messaging.ids.hasListener, isFalse);
      expect(messaging.opens.hasListener, isFalse);
      expect(messaging.foreground.hasListener, isFalse);
      session.dispose();
      tourist.dispose();
      villager.dispose();
      await messaging.ids.close();
      await messaging.opens.close();
      await messaging.foreground.close();
    });
    return (
      push: push,
      session: session,
      tourist: tourist,
      villager: villager,
      messaging: messaging,
      devices: devices,
      notifications: notifications,
    );
  }

  test('guest stays unregistered and login asks permission then syncs one secure installation', () async {
    var permissions = 0;
    final s = store(requestPermission: () async => permissions++);
    await settlePush();
    expect(s.messaging.registerCalls, 0);
    expect(s.devices.registrations, isEmpty);
    await login(s.tourist);
    expect(permissions, 1);
    expect(s.devices.registrations, hasLength(1));
    final entry = s.devices.registrations.single;
    expect(entry.token, s.tourist.accessToken);
    expect(entry.host, isFalse);
    expect(entry.key, matches(RegExp(r'^[a-f0-9]{64}$')));
    expect(entry.key, isNot(fid));
    s.messaging.ids.add(fid);
    await settlePush();
    expect(s.devices.registrations, hasLength(1));
    s.messaging.ids.add('bcdefghijklmnopqrstuvw');
    await settlePush();
    expect(s.devices.registrations, hasLength(2));
    expect(s.devices.registrations.last.key, entry.key);
  });

  test('a verified villager registers after the application is created without another login', () async {
    final repository = FakeVillagerRepository(applications: []);
    final s = store(villagerRepository: repository);
    final application = demoVillagerApplications.first;
    final phone = application.registration.phone;
    expect(await s.villager.requestCode(phone), isNull);
    expect(await s.villager.verifyCode('123456'), isNull);
    await settlePush();
    expect(s.session.isVillager, isTrue);
    expect(s.devices.registrations, isEmpty);
    repository.applications[phone] = application;
    expect(await s.villager.refreshStatus(), isNull);
    await settlePush();
    expect(s.devices.registrations.single.host, isTrue);
  });

  test(
    'denied permission leaves login working without uploading a registration',
    () async {
      final s = store();
      s.messaging.allowed = false;
      await login(s.tourist);
      expect(s.tourist.isSignedIn, isTrue);
      expect(s.devices.registrations, isEmpty);
      s.messaging.ids.add(fid);
      await settlePush();
      expect(s.devices.registrations, isEmpty);
    },
  );

  test('logout removes old binding and unregisters Firebase without opening late messages', () async {
    final s = store();
    await login(s.tourist);
    final token = s.tourist.accessToken!;
    s.session.signOut();
    s.messaging.opens.add({
      'notification_id': notificationFixture().id,
      'binding_id': binding,
    });
    await settlePush();
    expect(s.devices.removals, [token]);
    expect(s.messaging.unregisterCalls, 1);
    expect(s.push.takeDestination(), isNull);
  });

  test('cold-start tap waits for login and opens only an authenticated inbox item once', () async {
    final item = notificationFixture();
    final s = store(
      initial: {'notification_id': item.id, 'binding_id': binding},
    );
    var reads = 0;
    s.notifications.reader = (token, id, host) async {
      expect(token, s.tourist.accessToken);
      expect(id, item.id);
      expect(host, isFalse);
      reads++;
      return (item: item.asRead(DateTime.now()), unreadCount: 0);
    };
    await settlePush();
    expect(s.push.takeDestination(), isNull);
    await login(s.tourist);
    expect(s.push.takeDestination()?.route, item.route);
    s.messaging.opens.add({'notification_id': item.id, 'binding_id': binding});
    await settlePush();
    expect(reads, 1);
    expect(s.push.takeDestination(), isNull);
  });

  test(
    'wrong account binding and malformed push destinations are ignored',
    () async {
      final s = store();
      var reads = 0;
      s.notifications.reader = (token, id, host) async {
        reads++;
        return (item: notificationFixture(), unreadCount: 0);
      };
      await login(s.tourist);
      s.messaging.opens.add({
        'notification_id': notificationFixture().id,
        'binding_id': otherBinding,
      });
      s.messaging.opens.add({
        'notification_id': '../admin',
        'binding_id': binding,
      });
      s.messaging.opens.add({'route': 'https://evil.example'});
      await settlePush();
      expect(reads, 0);
      expect(s.push.takeDestination(), isNull);
    },
  );

  test(
    'late registration after logout is cleaned before a new account registers',
    () async {
      final s = store();
      final pending = Completer<String?>();
      String? firstToken;
      s.devices.loader = (token) {
        firstToken ??= token;
        return token == firstToken
            ? pending.future
            : Future.value(otherBinding);
      };
      await login(s.tourist);
      s.session.signOut();
      await login(s.tourist, 'other@example.com');
      pending.complete(binding);
      await settlePush();
      expect(s.devices.removals, [firstToken]);
      expect(s.devices.registrations.last.token, s.tourist.accessToken);
      s.messaging.opens.add({
        'notification_id': notificationFixture().id,
        'binding_id': binding,
      });
      await settlePush();
      expect(s.push.takeDestination(), isNull);
    },
  );

  test(
    'registration and notification lookup recover after temporary failure',
    () async {
      final s = store();
      var registrations = 0;
      s.devices.loader = (_) async {
        if (++registrations == 1) throw StateError('offline');
        return binding;
      };
      await login(s.tourist);
      expect(s.tourist.isSignedIn, isTrue);
      await s.push.refresh();
      await settlePush();
      expect(registrations, 2);
      var reads = 0;
      s.notifications.reader = (_, _, _) async {
        if (++reads == 1) throw StateError('offline');
        return (item: notificationFixture(), unreadCount: 0);
      };
      s.messaging.opens.add({
        'notification_id': notificationFixture().id,
        'binding_id': binding,
      });
      await settlePush();
      expect(s.push.takeDestination(), isNull);
      await s.push.refresh();
      await settlePush();
      expect(s.push.takeDestination()?.id, notificationFixture().id);
    },
  );

  test('foreground notification shows the preview once and its tap uses authenticated navigation', () async {
    final s = store();
    final item = notificationFixture();
    var reads = 0;
    s.notifications.reader = (token, id, host) async {
      expect(token, s.tourist.accessToken);
      expect(id, item.id);
      reads++;
      return (item: item, unreadCount: 0);
    };
    await login(s.tourist);
    s.messaging.foreground.add(foregroundMessage());
    s.messaging.foreground.add(foregroundMessage());
    await settlePush();
    expect(s.messaging.shown, hasLength(1));
    expect(s.messaging.shown.single.title, 'Reply received');
    expect(
      s.messaging.shown.single.body,
      'Village craft trail: Please arrive at 10 am.',
    );
    expect(reads, 0);
    s.messaging.opens.add(foregroundMessage().data);
    await settlePush();
    expect(reads, 1);
    expect(s.push.takeDestination()?.route, item.route);
    s.messaging.foreground.add(foregroundMessage());
    await settlePush();
    expect(s.messaging.shown, hasLength(1));
  });

  test(
    'guest and denied permission cannot show foreground notifications',
    () async {
      final s = store();
      s.messaging.foreground.add(foregroundMessage());
      await settlePush();
      expect(s.messaging.shown, isEmpty);
      s.messaging.allowed = false;
      await login(s.tourist);
      s.messaging.foreground.add(foregroundMessage());
      await settlePush();
      expect(s.messaging.shown, isEmpty);
    },
  );

  test(
    'foreground notifications reject other bindings and invalid destinations',
    () async {
      final s = store();
      await login(s.tourist);
      s.messaging.foreground.add(
        foregroundMessage(accountBinding: otherBinding),
      );
      final valid = foregroundMessage();
      for (final data in [
        {'notification_id': '../admin', 'binding_id': binding},
        {'binding_id': binding},
        {'notification_id': valid.data['notification_id']},
      ]) {
        s.messaging.foreground.add((
          title: valid.title,
          body: valid.body,
          data: data,
        ));
      }
      await settlePush();
      expect(s.messaging.shown, isEmpty);
    },
  );

  test(
    'iOS uses native Firebase presentation without a second local alert',
    () async {
      final s = store();
      s.messaging.devicePlatform = 'ios';
      await login(s.tourist);
      s.messaging.foreground.add(foregroundMessage());
      await settlePush();
      expect(s.messaging.shown, isEmpty);
    },
  );

  test('background lifecycle does not create a local duplicate', () async {
    final s = store();
    await login(s.tourist);
    s.push.didChangeAppLifecycleState(AppLifecycleState.paused);
    s.messaging.foreground.add(foregroundMessage());
    await settlePush();
    expect(s.messaging.shown, isEmpty);
    s.push.didChangeAppLifecycleState(AppLifecycleState.resumed);
    await settlePush();
    s.messaging.foreground.add(foregroundMessage());
    await settlePush();
    expect(s.messaging.shown, hasLength(1));
  });

  test('switching accounts clears alerts and rejects late messages for the old binding', () async {
    final s = store();
    await login(s.tourist);
    s.messaging.foreground.add(foregroundMessage());
    await settlePush();
    s.session.signOut();
    s.devices.loader = (_) async => otherBinding;
    await login(s.tourist, 'other@example.com');
    expect(s.messaging.clearCalls, greaterThan(0));
    s.messaging.foreground.add(foregroundMessage());
    await settlePush();
    expect(s.messaging.shown, hasLength(1));
    s.messaging.foreground.add(foregroundMessage(accountBinding: otherBinding));
    await settlePush();
    expect(s.messaging.shown, hasLength(2));
  });

  test('logout during native display clears the stale notification', () async {
    final s = store();
    final pending = Completer<void>();
    s.messaging.display = () => pending.future;
    await login(s.tourist);
    s.messaging.foreground.add(foregroundMessage());
    await settlePush();
    s.session.signOut();
    pending.complete();
    await settlePush();
    expect(s.messaging.clearCalls, greaterThan(0));
    expect(s.push.takeDestination(), isNull);
  });

  test('native display failure leaves the session working and allows a later delivery', () async {
    final s = store();
    await login(s.tourist);
    s.messaging.display = () async => throw StateError('display unavailable');
    s.messaging.foreground.add(foregroundMessage());
    await settlePush();
    expect(s.messaging.shown, isEmpty);
    expect(s.tourist.isSignedIn, isTrue);
    s.messaging.display = null;
    s.messaging.foreground.add(foregroundMessage());
    await settlePush();
    expect(s.messaging.shown, hasLength(1));
  });

  test('resume refreshes the backend registration and dispose removes Firebase listeners', () async {
    final s = store();
    await login(s.tourist);
    s.push.didChangeAppLifecycleState(AppLifecycleState.resumed);
    await settlePush();
    expect(s.devices.registrations, hasLength(2));
    expect(s.messaging.ids.hasListener, isTrue);
  });
}

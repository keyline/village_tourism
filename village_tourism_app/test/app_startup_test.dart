import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:setu/service/app_startup.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('preferences and notifications start together and both finish before launch', () async {
    final preferences = Completer<SharedPreferences>();
    final notifications = Completer<bool>();
    var preferencesStarted = false;
    var notificationsStarted = false;
    var finished = false;
    final starting =
        initializeAppServices(
          loadPreferences: () {
            preferencesStarted = true;
            return preferences.future;
          },
          initializeNotifications: () {
            notificationsStarted = true;
            return notifications.future;
          },
        ).then((startup) {
          finished = true;
          return startup;
        });
    expect(preferencesStarted, isTrue);
    expect(notificationsStarted, isTrue);
    final saved = await SharedPreferences.getInstance();
    preferences.complete(saved);
    await Future<void>.delayed(Duration.zero);
    expect(finished, isFalse);
    notifications.complete(true);
    final startup = await starting;
    expect(startup.preferences, same(saved));
    expect(startup.firebaseReady, isTrue);
  });

  test(
    'unavailable preferences do not prevent notification initialization',
    () async {
      final startup = await initializeAppServices(
        loadPreferences: () async => throw StateError('Storage unavailable'),
        initializeNotifications: () async => true,
      );
      expect(startup.preferences, isNull);
      expect(startup.firebaseReady, isTrue);
    },
  );

  test('unavailable notifications retain restored preferences', () async {
    final saved = await SharedPreferences.getInstance();
    final startup = await initializeAppServices(
      loadPreferences: () async => saved,
      initializeNotifications: () async => false,
    );
    expect(startup.preferences, same(saved));
    expect(startup.firebaseReady, isFalse);
  });
}

import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:setu/firebase_options.dart';
import 'package:setu/service/firebase_notifications.dart';
import 'package:setu/service/push_messaging.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  tearDown(() {
    debugDefaultTargetPlatformOverride = null;
  });

  for (final platform in [
    TargetPlatform.windows,
    TargetPlatform.linux,
    TargetPlatform.macOS,
  ]) {
    test('Firebase setup safely skips $platform', () async {
      debugDefaultTargetPlatformOverride = platform;
      expect(await initializeFirebaseNotifications(), isFalse);
      await requestPushNotificationPermission();
    });
  }

  test('native Firebase failure does not prevent app startup', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    expect(await initializeFirebaseNotifications(), isFalse);
    await requestPushNotificationPermission();
  });

  test('mobile configuration matches the registered SETU apps', () {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    final android = DefaultFirebaseOptions.currentPlatform;
    expect(android.projectId, 'setu-d74af');
    expect(android.appId, '1:160820401742:android:9c98c361354c3ffc94151f');
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    final ios = DefaultFirebaseOptions.currentPlatform;
    expect(ios.projectId, android.projectId);
    expect(ios.iosBundleId, 'com.setu.app');
    expect(ios.appId, '1:160820401742:ios:373a16fc473301b494151f');
  });

  group('foreground local notifications', () {
    const channel = MethodChannel('dexterous.com/flutter/local_notifications');
    const id = '00000000-0000-4000-8000-000000000001';
    const binding = '00000000-0000-4000-8000-000000000099';
    const ForegroundPushMessage message = (
      title: 'Reply received',
      body: 'Village craft trail: Please arrive at 10 am.',
      data: {'notification_id': id, 'binding_id': binding},
    );
    final calls = <MethodCall>[];
    Map<String, dynamic>? launch;
    var failInitialization = false;

    setUp(() {
      calls.clear();
      launch = null;
      failInitialization = false;
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      AndroidFlutterLocalNotificationsPlugin.registerWith();
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) async {
            calls.add(call);
            if (call.method == 'initialize') {
              if (failInitialization) {
                throw PlatformException(code: 'unavailable');
              }
              return true;
            }
            if (call.method == 'getNotificationAppLaunchDetails') return launch;
            return null;
          });
    });

    tearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, null);
    });

    test('uses the lotus, alert channel, preview, and only identifiers in the tap payload', () async {
      final messaging = FirebasePushMessaging();
      await messaging.showForeground(message);
      final initialized = calls.firstWhere(
        (call) => call.method == 'initialize',
      );
      expect(initialized.arguments['defaultIcon'], 'ic_notification');
      final channelArguments = calls
          .firstWhere((call) => call.method == 'createNotificationChannel')
          .arguments;
      expect(channelArguments['id'], 'setu_activity');
      expect(channelArguments['importance'], Importance.high.value);
      expect(channelArguments['playSound'], isTrue);
      final arguments = calls
          .singleWhere((call) => call.method == 'show')
          .arguments;
      expect(arguments['title'], message.title);
      expect(arguments['body'], message.body);
      expect(arguments['platformSpecifics']['icon'], 'ic_notification');
      expect(arguments['platformSpecifics']['channelId'], 'setu_activity');
      expect(arguments['platformSpecifics']['tag'], id);
      expect(arguments['platformSpecifics']['onlyAlertOnce'], isTrue);
      expect(arguments['platformSpecifics']['playSound'], isTrue);
      expect(jsonDecode(arguments['payload'] as String), {
        'notification_id': id,
        'binding_id': binding,
      });
      expect(calls.any((call) => call.method.contains('request')), isFalse);
    });

    test(
      'local taps enter the existing identifier-only message stream',
      () async {
        final messaging = FirebasePushMessaging();
        final opened = <Map<String, dynamic>>[];
        final subscription = messaging.openedMessages.listen(opened.add);
        addTearDown(subscription.cancel);
        await messaging.showForeground(message);
        for (final payload in [
          'invalid json',
          '{"route":"/admin"}',
          jsonEncode(message.data),
        ]) {
          await TestDefaultBinaryMessengerBinding
              .instance
              .defaultBinaryMessenger
              .handlePlatformMessage(
                channel.name,
                channel.codec.encodeMethodCall(
                  MethodCall('didReceiveNotificationResponse', {
                    'notificationId': 0,
                    'notificationResponseType': 0,
                    'payload': payload,
                  }),
                ),
                (_) {},
              );
        }
        await Future<void>.delayed(Duration.zero);
        expect(opened, [message.data]);
      },
    );

    test(
      'restores a local notification tap after the app was closed',
      () async {
        launch = {
          'notificationLaunchedApp': true,
          'notificationResponse': {
            'notificationId': 0,
            'notificationResponseType': 0,
            'payload': jsonEncode(message.data),
          },
        };
        expect(await FirebasePushMessaging().initialMessage(), message.data);
      },
    );

    test('iOS leaves foreground display to Firebase', () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      final messaging = FirebasePushMessaging();
      await messaging.showForeground(message);
      await messaging.clearForeground();
      expect(calls, isEmpty);
    });

    test(
      'native initialization can recover after a temporary failure',
      () async {
        final messaging = FirebasePushMessaging();
        failInitialization = true;
        await expectLater(
          messaging.showForeground(message),
          throwsA(isA<PlatformException>()),
        );
        failInitialization = false;
        await messaging.showForeground(message);
        expect(calls.where((call) => call.method == 'show'), hasLength(1));
      },
    );

    test('account cleanup removes displayed notifications', () async {
      final messaging = FirebasePushMessaging();
      await messaging.showForeground(message);
      await messaging.clearForeground();
      expect(calls.last.method, 'cancelAll');
    });
  });
}

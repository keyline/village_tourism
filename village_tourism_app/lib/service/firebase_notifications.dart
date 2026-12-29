import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';

import '../firebase_options.dart';
import 'push_messaging.dart';

bool get supportsFirebaseNotifications =>
    !kIsWeb &&
    (defaultTargetPlatform == TargetPlatform.android ||
        defaultTargetPlatform == TargetPlatform.iOS);

Future<bool> initializeFirebaseNotifications() async {
  if (!supportsFirebaseNotifications) return false;
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    FirebaseMessaging.onBackgroundMessage(
      firebaseNotificationBackgroundHandler,
    );
    await FirebaseMessaging.instance
        .setForegroundNotificationPresentationOptions(
          alert: true,
          badge: true,
          sound: true,
        );
    return true;
  } catch (_) {
    debugPrint('Push notifications could not be initialized.');
    return false;
  }
}

Future<void> requestPushNotificationPermission() async {
  if (!supportsFirebaseNotifications || Firebase.apps.isEmpty) return;
  try {
    await FirebaseMessaging.instance.requestPermission();
  } catch (_) {
    debugPrint('Notification permission could not be requested.');
  }
}

@pragma('vm:entry-point')
Future<void> firebaseNotificationBackgroundHandler(
  RemoteMessage message,
) async {
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
}

Stream<void> get firebaseNotificationUpdates =>
    FirebaseMessaging.onMessage.map<void>((_) {});

class FirebasePushMessaging implements PushMessaging {
  FirebaseMessaging get _messaging => FirebaseMessaging.instance;

  @override
  Stream<String> get registrations => _messaging.onRegistered;

  @override
  Stream<Map<String, dynamic>> get openedMessages =>
      FirebaseMessaging.onMessageOpenedApp.map((message) => message.data);

  @override
  Future<Map<String, dynamic>?> initialMessage() async =>
      (await _messaging.getInitialMessage())?.data;

  @override
  String get platform =>
      defaultTargetPlatform == TargetPlatform.iOS ? 'ios' : 'android';

  @override
  Future<bool> register() async {
    final settings = await _messaging.getNotificationSettings();
    if (settings.authorizationStatus != AuthorizationStatus.authorized &&
        settings.authorizationStatus != AuthorizationStatus.provisional) {
      return false;
    }
    await _messaging.setAutoInitEnabled(true);
    await _messaging.register();
    return true;
  }

  @override
  Future<void> unregister() async {
    await _messaging.setAutoInitEnabled(false);
    await _messaging.unregister();
  }
}

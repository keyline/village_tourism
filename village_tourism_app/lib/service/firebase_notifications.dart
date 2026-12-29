import 'dart:async';
import 'dart:convert';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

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
  final _localNotifications = FlutterLocalNotificationsPlugin();
  final _localOpens = StreamController<Map<String, dynamic>>.broadcast();
  Future<void>? _localReady;
  static const _channel = AndroidNotificationChannel(
    'setu_activity',
    'SETU activity',
    description: 'Enquiry replies and account updates',
    importance: Importance.high,
  );

  FirebaseMessaging get _messaging => FirebaseMessaging.instance;

  @override
  Stream<String> get registrations => _messaging.onRegistered;

  @override
  Stream<Map<String, dynamic>> get openedMessages => Stream.multi((controller) {
    final remote = FirebaseMessaging.onMessageOpenedApp.listen(
      (message) => controller.add(message.data),
      onError: controller.addError,
    );
    final local = _localOpens.stream.listen(controller.add);
    controller.onCancel = () async {
      await remote.cancel();
      await local.cancel();
    };
  }, isBroadcast: true);

  @override
  Stream<ForegroundPushMessage> get foregroundMessages => FirebaseMessaging
      .onMessage
      .where((message) => message.notification != null)
      .map(
        (message) => (
          title: message.notification!.title ?? 'SETU',
          body: message.notification!.body ?? 'Open SETU to view your update.',
          data: Map<String, dynamic>.unmodifiable(message.data),
        ),
      );

  Future<void> _initializeLocalNotifications() async {
    if (platform != 'android') return;
    try {
      await (_localReady ??= _configureLocalNotifications());
    } catch (_) {
      _localReady = null;
      rethrow;
    }
  }

  Future<void> _configureLocalNotifications() async {
    await _localNotifications.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('ic_notification'),
      ),
      onDidReceiveNotificationResponse: (response) {
        final data = _decodePayload(response.payload);
        if (data != null) _localOpens.add(data);
      },
    );
    await _localNotifications
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >()
        ?.createNotificationChannel(_channel);
  }

  Map<String, dynamic>? _decodePayload(String? payload) {
    if (payload == null) return null;
    try {
      final data = jsonDecode(payload);
      if (data is Map<String, dynamic> &&
          data['notification_id'] is String &&
          data['binding_id'] is String) {
        return {
          'notification_id': data['notification_id'],
          'binding_id': data['binding_id'],
        };
      }
    } catch (_) {}
    return null;
  }

  @override
  Future<void> showForeground(ForegroundPushMessage message) async {
    if (platform != 'android') return;
    await _initializeLocalNotifications();
    await _localNotifications.show(
      id: 0,
      title: message.title,
      body: message.body,
      notificationDetails: NotificationDetails(
        android: AndroidNotificationDetails(
          _channel.id,
          _channel.name,
          channelDescription: _channel.description,
          icon: 'ic_notification',
          importance: Importance.high,
          priority: Priority.high,
          tag: message.data['notification_id'] as String,
          onlyAlertOnce: true,
          visibility: NotificationVisibility.private,
          styleInformation: BigTextStyleInformation(message.body),
        ),
      ),
      payload: jsonEncode({
        'notification_id': message.data['notification_id'],
        'binding_id': message.data['binding_id'],
      }),
    );
  }

  @override
  Future<void> clearForeground() async {
    if (platform != 'android') return;
    await _initializeLocalNotifications();
    await _localNotifications.cancelAll();
  }

  @override
  Future<Map<String, dynamic>?> initialMessage() async {
    if (platform == 'android') {
      try {
        await _initializeLocalNotifications();
        final launch = await _localNotifications
            .getNotificationAppLaunchDetails();
        if (launch?.didNotificationLaunchApp == true) {
          final data = _decodePayload(launch?.notificationResponse?.payload);
          if (data != null) return data;
        }
      } catch (_) {
        debugPrint('Local notification launch details are unavailable.');
      }
    }
    return (await _messaging.getInitialMessage())?.data;
  }

  @override
  String get platform =>
      defaultTargetPlatform == TargetPlatform.iOS ? 'ios' : 'android';

  @override
  Future<bool> register() async {
    try {
      await _initializeLocalNotifications();
    } catch (_) {
      debugPrint('Foreground notification display is unavailable.');
    }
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

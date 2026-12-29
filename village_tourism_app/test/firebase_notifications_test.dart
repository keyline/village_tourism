import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:setu/firebase_options.dart';
import 'package:setu/service/firebase_notifications.dart';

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
}

import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'service/firebase_notifications.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  LicenseRegistry.addLicense(() async* {
    final license = await rootBundle.loadString('assets/fonts/OFL.txt');
    yield LicenseEntryWithLineBreaks(['Manrope'], license);
    final headingLicense = await rootBundle.loadString(
      'assets/fonts/Lora-OFL.txt',
    );
    yield LicenseEntryWithLineBreaks(['Lora'], headingLicense);
  });
  SharedPreferences? preferences;
  try {
    preferences = await SharedPreferences.getInstance();
  } catch (error) {
    debugPrint('Could not restore the selected location: $error');
  }
  final firebaseReady = await initializeFirebaseNotifications();
  runApp(
    TourismApp(
      preferences: preferences,
      notificationUpdates: firebaseReady ? firebaseNotificationUpdates : null,
      pushMessaging: firebaseReady ? FirebasePushMessaging() : null,
      requestPushPermission: firebaseReady
          ? requestPushNotificationPermission
          : null,
    ),
  );
}

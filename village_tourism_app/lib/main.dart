import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'app.dart';
import 'service/app_startup.dart';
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
  final startup = await initializeAppServices();
  final firebaseReady = startup.firebaseReady;
  runApp(
    TourismApp(
      preferences: startup.preferences,
      notificationUpdates: firebaseReady ? firebaseNotificationUpdates : null,
      pushMessaging: firebaseReady ? FirebasePushMessaging() : null,
      requestPushPermission: firebaseReady
          ? requestPushNotificationPermission
          : null,
    ),
  );
}

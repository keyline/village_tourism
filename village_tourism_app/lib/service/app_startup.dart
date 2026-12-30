import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'firebase_notifications.dart';

Future<({SharedPreferences? preferences, bool firebaseReady})>
initializeAppServices({
  Future<SharedPreferences> Function()? loadPreferences,
  Future<bool> Function()? initializeNotifications,
}) async {
  Future<SharedPreferences?> restorePreferences() async {
    try {
      return await (loadPreferences ?? SharedPreferences.getInstance)();
    } catch (error) {
      debugPrint('Could not restore the selected location: $error');
      return null;
    }
  }

  final (preferences, firebaseReady) = await (
    restorePreferences(),
    (initializeNotifications ?? initializeFirebaseNotifications)(),
  ).wait;
  return (preferences: preferences, firebaseReady: firebaseReady);
}

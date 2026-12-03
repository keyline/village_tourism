import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AppPreferencesProvider extends ChangeNotifier {
  AppPreferencesProvider(this.preferences) {
    largerText = preferences?.get('larger_text') == true;
    reduceMotion = preferences?.get('reduce_motion') == true;
    final saved = preferences?.get('read_notifications');
    if (saved is List<String>) _read.addAll(saved);
  }

  final SharedPreferences? preferences;
  bool largerText = false;
  bool reduceMotion = false;
  String? saveError;
  final Set<String> _read = {};
  Future<void> _pendingSave = Future.value();
  bool _disposed = false;

  bool isRead(String account, String id) => _read.contains('$account|$id');

  void markRead(String account, Iterable<String> ids) {
    if (account.isEmpty) return;
    final before = _read.length;
    _read.addAll(ids.map((id) => '$account|$id'));
    if (_read.length == before) return;
    while (_read.length > 300) {
      _read.remove(_read.first);
    }
    _save();
  }

  void setLargerText(bool value) {
    largerText = value;
    _save();
  }

  void setReduceMotion(bool value) {
    reduceMotion = value;
    _save();
  }

  Future<void> retrySave() {
    _save();
    return _pendingSave;
  }

  void _save() {
    final text = largerText;
    final motion = reduceMotion;
    final read = _read.toList();
    saveError = null;
    notifyListeners();
    _pendingSave = _pendingSave.then((_) async {
      try {
        final results = [
          await preferences?.setBool('larger_text', text),
          await preferences?.setBool('reduce_motion', motion),
          await preferences?.setStringList('read_notifications', read),
        ];
        if (results.contains(false)) {
          throw StateError('Preference write failed');
        }
        saveError = null;
      } catch (_) {
        saveError = 'Could not save your preferences. Please try again.';
      }
      if (!_disposed) notifyListeners();
    });
    unawaited(_pendingSave);
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}

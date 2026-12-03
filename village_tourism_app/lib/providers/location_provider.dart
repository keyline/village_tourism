import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/demo_locations.dart';
import '../models/tourism_state.dart';
import '../models/village.dart';

class LocationProvider extends ChangeNotifier {
  LocationProvider([this._preferences]) {
    _restore();
  }

  static const preferenceKey = 'selected_location';
  final SharedPreferences? _preferences;
  TourismState _state = tourismStates.first;
  Village? _village;
  Future<void> _pendingSave = Future.value();

  TourismState get state => _state;
  Village? get village => _village;

  void selectState(String stateId) {
    final selected = tourismStates
        .where((state) => state.id == stateId)
        .firstOrNull;
    if (selected == null) {
      throw ArgumentError.value(stateId, 'stateId', 'Unknown state');
    }
    if (_state.id == selected.id) return;
    _state = selected;
    _village = null;
    notifyListeners();
    _save();
  }

  void selectVillage(String? villageId) {
    final selected = villageId == null
        ? null
        : villagesForState(_state.id)
              .where((village) => village.id == villageId)
              .firstOrNull;
    if (villageId != null && selected == null) {
      throw ArgumentError.value(
        villageId,
        'villageId',
        'Village is outside the selected state',
      );
    }
    if (_village?.id == selected?.id) return;
    _village = selected;
    notifyListeners();
    _save();
  }

  void _restore() {
    try {
      final stored = _preferences?.get(preferenceKey);
      if (stored is! String) return;
      final decoded = jsonDecode(stored);
      if (decoded is! Map<String, dynamic>) return;
      final savedState = tourismStates
          .where((state) => state.id == decoded['stateId'])
          .firstOrNull;
      if (savedState == null) return;
      _state = savedState;
      _village = villagesForState(_state.id)
          .where((village) => village.id == decoded['villageId'])
          .firstOrNull;
    } on FormatException {
      // An invalid saved selection falls back to the initial location.
    }
  }

  void _save() {
    final value = jsonEncode({'stateId': _state.id, 'villageId': _village?.id});
    _pendingSave = _pendingSave.then((_) async {
      try {
        await _preferences?.setString(preferenceKey, value);
      } catch (error) {
        debugPrint('Could not save the selected location: $error');
      }
    });
    unawaited(_pendingSave);
  }
}

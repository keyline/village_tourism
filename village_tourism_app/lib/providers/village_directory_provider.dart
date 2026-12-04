import 'package:flutter/foundation.dart';

import '../data/location_repository.dart';
import '../models/tourism_state.dart';
import '../models/village.dart';

class VillageDirectoryProvider extends ChangeNotifier {
  VillageDirectoryProvider(this._repository);

  final LocationRepository _repository;
  List<TourismState> _states = const [];
  List<Village> _villages = const [];
  TourismState? _state;
  Village? _village;
  String? _error;
  bool _loadingStates = false;
  bool _loadingVillages = false;
  bool _disposed = false;
  int _requestVersion = 0;

  List<TourismState> get states => _states;
  List<Village> get villages => _villages;
  TourismState? get state => _state;
  Village? get village => _village;
  String? get error => _error;
  bool get loadingStates => _loadingStates;
  bool get isLoading => _loadingStates || _loadingVillages;
  bool get canSelectVillage =>
      !isLoading && _error == null && _villages.isNotEmpty;

  bool _isCurrent(int version) => !_disposed && version == _requestVersion;

  Future<void> load({String? stateId, String? villageId}) async {
    final version = ++_requestVersion;
    _loadingStates = true;
    _loadingVillages = false;
    _states = const [];
    _villages = const [];
    _state = null;
    _village = null;
    _error = null;
    notifyListeners();
    try {
      final states = await _repository.fetchStates();
      if (!_isCurrent(version)) return;
      _states = List.unmodifiable(states);
    } catch (_) {
      if (!_isCurrent(version)) return;
      _loadingStates = false;
      _error = 'Could not load locations. Check your connection and try again.';
      notifyListeners();
      return;
    }
    _loadingStates = false;
    if (_states.isEmpty) {
      notifyListeners();
      return;
    }
    final selected =
        _states.where((item) => item.id == stateId).firstOrNull ??
        _states.first;
    await selectState(selected.id, villageId: villageId);
  }

  Future<void> selectState(String stateId, {String? villageId}) async {
    final selected = _states.where((item) => item.id == stateId).firstOrNull;
    if (selected == null || _disposed) return;
    final version = ++_requestVersion;
    _state = selected;
    _village = null;
    _villages = const [];
    _loadingVillages = true;
    _error = null;
    notifyListeners();
    try {
      final villages = await _repository.fetchVillages(selected);
      if (!_isCurrent(version)) return;
      _villages = List.unmodifiable(villages);
      _village = _villages.where((item) => item.id == villageId).firstOrNull;
    } catch (_) {
      if (!_isCurrent(version)) return;
      _error = 'Could not load villages. Check your connection and try again.';
    }
    _loadingVillages = false;
    notifyListeners();
  }

  void selectVillage(String? villageId) {
    if (!canSelectVillage) return;
    _village = _villages.where((item) => item.id == villageId).firstOrNull;
    notifyListeners();
  }

  Future<void> retry() => _state == null ? load() : selectState(_state!.id);

  Future<void> refresh() => load(stateId: _state?.id, villageId: _village?.id);

  @override
  void dispose() {
    _disposed = true;
    _requestVersion++;
    super.dispose();
  }
}

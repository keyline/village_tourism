import 'package:flutter/foundation.dart';

import '../data/location_repository.dart';
import '../models/tourism_state.dart';
import '../models/village.dart';

class VillageDirectoryProvider extends ChangeNotifier {
  VillageDirectoryProvider(this._repository);

  final LocationRepository _repository;
  List<TourismState> _states = const [];
  List<Village> _villages = const [];
  final Map<String, Village> _knownVillages = {};
  final Set<String> _selectedVillageIds = {};
  TourismState? _state;
  Village? _village;
  String? _error;
  bool _loadingStates = false;
  bool _loadingVillages = false;
  bool _disposed = false;
  int _requestVersion = 0;

  List<TourismState> get states => _states;
  List<Village> get villages => _villages;
  Iterable<Village> get availableVillages => _knownVillages.values;
  List<Village> get selectedVillages => List.unmodifiable(
    _selectedVillageIds.map((id) => _knownVillages[id]).whereType<Village>(),
  );
  TourismState? get state => _state;
  Village? get village => _village;
  String? get error => _error;
  bool get loadingStates => _loadingStates;
  bool get isLoading => _loadingStates || _loadingVillages;
  bool get canSelectVillage =>
      !isLoading && _error == null && _villages.isNotEmpty;

  bool _isCurrent(int version) => !_disposed && version == _requestVersion;

  Future<void> load({
    String? stateId,
    String? villageId,
    Iterable<Village> selectedVillages = const [],
  }) async {
    final version = ++_requestVersion;
    _loadingStates = true;
    _loadingVillages = false;
    _states = const [];
    _villages = const [];
    _state = null;
    _village = null;
    _knownVillages.clear();
    _selectedVillageIds.clear();
    for (final village in selectedVillages) {
      _knownVillages[village.id] = village;
      _selectedVillageIds.add(village.id);
    }
    _error = null;
    notifyListeners();
    try {
      final states = await _repository.fetchStates();
      if (!_isCurrent(version)) return;
      _states = List.unmodifiable(states);
      _knownVillages.removeWhere(
        (_, village) => !_states.any((state) => state.id == village.state.id),
      );
      _selectedVillageIds.removeWhere((id) => !_knownVillages.containsKey(id));
      final current =
          _states.where((state) => state.id == stateId).firstOrNull ??
          _states.firstOrNull;
      final otherStates = _states
          .where(
            (state) =>
                state.id != current?.id &&
                selectedVillages.any((village) => village.state.id == state.id),
          )
          .toList();
      final results = await Future.wait(
        otherStates.map(_repository.fetchVillages),
      );
      if (!_isCurrent(version)) return;
      for (var index = 0; index < otherStates.length; index++) {
        _cacheVillages(otherStates[index], results[index]);
      }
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
      _cacheVillages(selected, villages);
      _village = _villages.where((item) => item.id == villageId).firstOrNull;
    } catch (_) {
      if (!_isCurrent(version)) return;
      _error = 'Could not load villages. Check your connection and try again.';
    }
    _loadingVillages = false;
    notifyListeners();
  }

  void _cacheVillages(TourismState state, List<Village> villages) {
    _knownVillages.removeWhere((_, village) => village.state.id == state.id);
    for (final village in villages) {
      _knownVillages[village.id] = village;
    }
    _selectedVillageIds.removeWhere((id) => !_knownVillages.containsKey(id));
  }

  void selectVillage(String? villageId) {
    if (!canSelectVillage) return;
    _village = _villages.where((item) => item.id == villageId).firstOrNull;
    notifyListeners();
  }

  void setVillageSelected(String id, bool selected) {
    if (selected &&
        (!canSelectVillage || !_villages.any((village) => village.id == id))) {
      return;
    }
    if (selected) {
      _selectedVillageIds.add(id);
    } else {
      _selectedVillageIds.remove(id);
    }
    notifyListeners();
  }

  Future<void> retry() => _state == null ? refresh() : selectState(_state!.id);

  Future<void> refresh() => load(
    stateId: _state?.id,
    villageId: _village?.id,
    selectedVillages: selectedVillages,
  );

  @override
  void dispose() {
    _disposed = true;
    _requestVersion++;
    super.dispose();
  }
}

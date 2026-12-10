import 'package:flutter/foundation.dart';

import '../data/location_repository.dart';
import '../models/tourism_state.dart';
import '../models/tourism_district.dart';
import '../models/village.dart';

class VillageDirectoryProvider extends ChangeNotifier {
  VillageDirectoryProvider(this._repository, {this.requireDistrict = true});

  final LocationRepository _repository;
  final bool requireDistrict;
  List<TourismState> _states = const [];
  List<TourismDistrict> _districtRecords = const [];
  bool _selectDefaultState = true;
  List<Village> _allVillages = const [];
  final Set<String> _selectedVillageIds = {};
  TourismState? _state;
  String? _district;
  Village? _village;
  String? _error;
  bool _loadingStates = false;
  bool _loadingVillages = false;
  bool _disposed = false;
  int _requestVersion = 0;

  List<TourismState> get states => _states;
  Map<String, String> get districts => {
    for (final district in _districtRecords) district.id: district.name,
  };
  TourismDistrict? get districtRecord =>
      _districtRecords.where((item) => item.id == _district).firstOrNull;
  String? get district => _district;
  List<Village> get villages {
    if (_district == null) {
      return !requireDistrict || districts.isEmpty ? _allVillages : const [];
    }
    return List.unmodifiable(
      _allVillages.where((village) => village.districtKey == _district),
    );
  }

  Iterable<Village> get availableVillages => villages;
  List<Village> get selectedVillages {
    final available = {for (final village in villages) village.id: village};
    return List.unmodifiable(
      _selectedVillageIds.map((id) => available[id]).whereType<Village>(),
    );
  }

  TourismState? get state => _state;
  Village? get village => _village;
  String? get error => _error;
  bool get loadingStates => _loadingStates;
  bool get isLoading => _loadingStates || _loadingVillages;
  bool get canSelectVillage =>
      !isLoading && _error == null && villages.isNotEmpty;
  bool _isCurrent(int version) => !_disposed && version == _requestVersion;

  Future<void> load({
    String? stateId,
    bool selectDefaultState = true,
    String? villageId,
    String? districtId,
    Iterable<Village> selectedVillages = const [],
  }) async {
    _selectDefaultState = selectDefaultState;
    _districtRecords = const [];
    final version = ++_requestVersion;
    _loadingStates = true;
    _loadingVillages = false;
    _states = const [];
    _allVillages = const [];
    _state = null;
    _district = null;
    _village = null;
    _selectedVillageIds.clear();
    _selectedVillageIds.addAll(selectedVillages.map((village) => village.id));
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
      _selectedVillageIds.clear();
      notifyListeners();
      return;
    }
    final selected =
        _states.where((item) => item.id == stateId).firstOrNull ??
        (selectDefaultState ? _states.first : null);
    if (selected == null) {
      notifyListeners();
      return;
    }
    _state = selected;
    _district = districtId;
    await selectState(selected.id, villageId: villageId);
  }

  Future<void> selectState(String stateId, {String? villageId}) async {
    final selected = _states.where((item) => item.id == stateId).firstOrNull;
    if (_disposed) return;
    if (stateId.isEmpty) {
      _requestVersion++;
      _state = null;
      _district = null;
      _village = null;
      _districtRecords = const [];
      _allVillages = const [];
      _selectedVillageIds.clear();
      _loadingVillages = false;
      _error = null;
      notifyListeners();
      return;
    }
    if (selected == null) return;
    final previousDistrict = _state?.id == stateId ? _district : null;
    if (_state != null && _state!.id != stateId) _selectedVillageIds.clear();
    final version = ++_requestVersion;
    _state = selected;
    _district = null;
    _village = null;
    _allVillages = const [];
    _districtRecords = const [];
    _loadingVillages = true;
    _error = null;
    notifyListeners();
    try {
      final loadedDistricts = await _repository.fetchDistricts(selected);
      if (!_isCurrent(version)) return;
      final loaded = await _repository.fetchVillages(selected);
      if (!_isCurrent(version)) return;
      _allVillages = List.unmodifiable(loaded);
      _districtRecords = List.unmodifiable(loadedDistricts);
      _village = loaded.where((item) => item.id == villageId).firstOrNull;
      final primaryId = villageId ?? _selectedVillageIds.firstOrNull;
      final primary = loaded.where((item) => item.id == primaryId).firstOrNull;
      _district = primary != null && primary.district.isNotEmpty
          ? primary.districtKey
          : districts.containsKey(previousDistrict)
          ? previousDistrict
          : _selectDefaultState && districts.length == 1
          ? districts.keys.first
          : null;
      _selectedVillageIds.removeWhere(
        (id) => !villages.any((village) => village.id == id),
      );
    } catch (_) {
      if (!_isCurrent(version)) return;
      _error = 'Could not load villages. Check your connection and try again.';
    }
    _loadingVillages = false;
    notifyListeners();
  }

  void selectDistrict(String? id) {
    if (isLoading ||
        (id != null && id.isNotEmpty && !districts.containsKey(id))) {
      return;
    }
    _district = id == null || id.isEmpty ? null : id;
    _village = null;
    _selectedVillageIds.clear();
    notifyListeners();
  }

  void selectVillage(String? villageId) {
    if (isLoading ||
        (requireDistrict && _district == null && districts.isNotEmpty)) {
      return;
    }
    _village = villages.where((item) => item.id == villageId).firstOrNull;
    _selectedVillageIds.clear();
    if (_village != null) _selectedVillageIds.add(_village!.id);
    notifyListeners();
  }

  void setVillageSelected(String id, bool selected) {
    if (selected &&
        (!canSelectVillage || !villages.any((village) => village.id == id))) {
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
    selectDefaultState: _selectDefaultState,
    villageId: _village?.id,
    districtId: _district,
    selectedVillages: selectedVillages,
  );

  @override
  void dispose() {
    _disposed = true;
    _requestVersion++;
    super.dispose();
  }
}

import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/location_repository.dart';
import '../data/tourist_catalog_repository.dart';
import '../models/app_banner.dart';
import '../models/tourist_listing.dart';
import '../service/api_error.dart';
import 'village_directory_provider.dart';

class TouristCatalogProvider extends ChangeNotifier {
  TouristCatalogProvider(
    this._repository,
    LocationRepository locations, {
    this._preferences,
  }) : directory = VillageDirectoryProvider(locations, requireDistrict: false) {
    directory.addListener(_notify);
  }
  final TouristCatalogRepository _repository;
  final SharedPreferences? _preferences;
  static const locationPreferenceKey = 'tourist_catalog_location';
  Future<void> _pendingSave = Future.value();
  final VillageDirectoryProvider directory;
  List<TouristListing> _items = const [];
  List<TouristListing> get items => _items;
  String _query = '';
  String get query => _query;
  String? _module;
  String? get module => _module;
  String _sort = 'newest';
  String get sort => _sort;
  String? error;
  bool isLoading = false;
  bool isLoadingMore = false;
  int total = 0;
  int _page = 0;
  int _lastPage = 1;
  bool get hasMore => _page > 0 && _page < _lastPage;
  bool _disposed = false;
  bool _started = false;
  int _revision = 0;
  List<TouristListing> attractions = const [];
  int attractionsTotal = 0;
  bool isLoadingAttractions = false;
  String? attractionsError;
  bool _attractionsEnabled = false;
  String? _attractionsScope;
  int _attractionsRevision = 0;
  Future<void>? _attractionsRequest;
  List<AppBanner> banners = const [];
  bool isLoadingBanners = false;
  String? bannersError;
  bool _bannersLoaded = false;
  Future<void>? _bannersRequest;

  Map<String, dynamic> get filters => {
    if (_query.isNotEmpty) 'q': _query,
    if (_module != null) 'module': _module,
    ..._locationFilters,
    'sort': _sort,
  };

  Map<String, dynamic> get _locationFilters => {
    if (directory.state?.databaseId case final int state) 'state_id': state,
    if (directory.district != null) 'district_id': directory.district,
    if (directory.village != null) 'village_id': directory.village!.id,
  };

  Future<void> start() async {
    if (_started || _disposed) return;
    _started = true;
    isLoading = true;
    _notify();
    Map<String, dynamic> saved = {};
    try {
      final value = _preferences?.get(locationPreferenceKey);
      final decoded = value is String ? jsonDecode(value) : null;
      if (decoded is Map<String, dynamic>) saved = decoded;
    } on FormatException {
      // Ignore an invalid saved location and use the public catalogue.
    }
    await directory.load(
      selectDefaultState: false,
      stateId: saved['state'] is String ? saved['state'] as String : null,
      districtId: saved['district'] is String
          ? saved['district'] as String
          : null,
      villageId: saved['village'] is String ? saved['village'] as String : null,
    );
    if (!_disposed) await refresh();
  }

  Future<void> setQuery(String value) {
    _query = value.trim();
    return refresh();
  }

  Future<void> setModule(String? value) {
    if (value != null && !touristListingModules.containsKey(value)) {
      throw ArgumentError.value(value, 'module');
    }
    _module = value;
    return refresh();
  }

  Future<void> setSort(String value) {
    if (!['newest', 'name'].contains(value)) throw ArgumentError.value(value);
    _sort = value;
    return refresh();
  }

  Future<void> selectState(String id) async {
    final locations = directory.selectState(id);
    await Future.wait([locations, refresh()]);
    _saveLocation();
    if (_attractionsEnabled) await loadAttractions();
  }

  Future<void> selectDistrict(String? id) {
    directory.selectDistrict(id);
    _saveLocation();
    return refresh();
  }

  Future<void> selectVillage(String? id) {
    directory.selectVillage(id);
    _saveLocation();
    return refresh();
  }

  Future<void> browseVillage(String id) {
    _query = '';
    _module = null;
    directory.selectVillage(id);
    _saveLocation();
    return refresh();
  }

  Future<void> reset() async {
    _query = '';
    _module = null;
    _sort = 'newest';
    await directory.selectState('');
    _saveLocation();
    await refresh();
  }

  Future<void> refresh() async {
    if (_disposed) return;
    final revision = ++_revision;
    isLoading = true;
    isLoadingMore = false;
    error = null;
    _items = const [];
    total = 0;
    _page = 0;
    if (_attractionsEnabled) unawaited(loadAttractions());
    _notify();
    try {
      final result = await _repository.fetchListings(filters: filters);
      if (_disposed || revision != _revision) return;
      _items = List.unmodifiable(result.items);
      total = result.total;
      _page = result.page;
      _lastPage = result.lastPage;
    } catch (exception) {
      if (!_disposed && revision == _revision) {
        error = exception is FormatException
            ? 'Could not load listings. Please try again.'
            : apiErrorMessage(exception);
      }
    } finally {
      if (!_disposed && revision == _revision) {
        isLoading = false;
        _notify();
      }
    }
  }

  Future<void> refreshDiscovery() => Future.wait([
    refresh(),
    loadAttractions(force: true),
    loadBanners(force: true),
  ]);

  Future<void> loadBanners({bool force = false}) {
    if (_disposed) return Future.value();
    if (isLoadingBanners) return _bannersRequest ?? Future.value();
    if (_bannersLoaded && !force) return Future.value();
    return _bannersRequest = _fetchBanners();
  }

  Future<void> _fetchBanners() async {
    isLoadingBanners = true;
    bannersError = null;
    _notify();
    try {
      final result = await _repository.fetchBanners();
      if (_disposed) return;
      banners = List.unmodifiable(result);
      _bannersLoaded = true;
    } catch (_) {
      if (!_disposed) bannersError = 'Could not load banners.';
    } finally {
      if (!_disposed) {
        isLoadingBanners = false;
        _notify();
      }
    }
  }

  Future<void> loadAttractions({bool force = false}) {
    _attractionsEnabled = true;
    if (_disposed || !_started) return Future.value();
    final location = _locationFilters;
    if (location.isEmpty) {
      _attractionsRevision++;
      _attractionsScope = null;
      attractions = const [];
      attractionsTotal = 0;
      attractionsError = null;
      isLoadingAttractions = false;
      _notify();
      return Future.value();
    }
    if (directory.isLoading) {
      _attractionsRevision++;
      _attractionsScope = null;
      attractions = const [];
      attractionsTotal = 0;
      attractionsError = null;
      isLoadingAttractions = true;
      _notify();
      return Future.value();
    }
    final scope = jsonEncode(location);
    if (scope == _attractionsScope && (!force || isLoadingAttractions)) {
      return _attractionsRequest ?? Future.value();
    }
    _attractionsScope = scope;
    return _attractionsRequest = _fetchAttractions(
      location,
      ++_attractionsRevision,
    );
  }

  Future<void> _fetchAttractions(
    Map<String, dynamic> location,
    int revision,
  ) async {
    isLoadingAttractions = true;
    attractionsError = null;
    attractions = const [];
    attractionsTotal = 0;
    _notify();
    try {
      final result = await _repository.fetchListings(
        filters: {...location, 'module': 'attractions', 'sort': 'newest'},
      );
      if (_disposed || revision != _attractionsRevision) return;
      attractions = List.unmodifiable(
        result.items.where((item) => item.module == 'attractions').take(6),
      );
      attractionsTotal = result.total;
    } catch (_) {
      if (!_disposed && revision == _attractionsRevision) {
        attractionsError = 'Could not load attractions. Please try again.';
      }
    } finally {
      if (!_disposed && revision == _attractionsRevision) {
        isLoadingAttractions = false;
        _notify();
      }
    }
  }

  Future<void> loadMore() async {
    if (_disposed || isLoading || isLoadingMore || !hasMore) return;
    final revision = _revision;
    isLoadingMore = true;
    error = null;
    _notify();
    try {
      final result = await _repository.fetchListings(
        filters: filters,
        page: _page + 1,
      );
      if (_disposed || revision != _revision) return;
      final merged = {for (final item in _items) item.key: item};
      for (final item in result.items) {
        merged[item.key] = item;
      }
      _items = List.unmodifiable(merged.values);
      _page = result.page;
      _lastPage = result.lastPage;
      total = result.total;
    } catch (exception) {
      if (!_disposed && revision == _revision) {
        error = 'Could not load more listings. Please try again.';
      }
    } finally {
      if (!_disposed && revision == _revision) {
        isLoadingMore = false;
        _notify();
      }
    }
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  void _saveLocation() {
    final value = jsonEncode({
      'state': directory.state?.id,
      'district': directory.district,
      'village': directory.village?.id,
    });
    _pendingSave = _pendingSave.then((_) async {
      try {
        await _preferences?.setString(locationPreferenceKey, value);
      } catch (_) {
        // Location preferences must not prevent browsing.
      }
    });
  }

  @override
  void dispose() {
    _disposed = true;
    _revision++;
    _attractionsRevision++;
    directory.removeListener(_notify);
    directory.dispose();
    super.dispose();
  }
}

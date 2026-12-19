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
    _initialStateSelectionCompleted =
        _preferences?.getBool(initialStateSelectionKey) ?? false;
    directory.addListener(_directoryChanged);
  }
  final TouristCatalogRepository _repository;
  final SharedPreferences? _preferences;
  static const locationPreferenceKey = 'tourist_catalog_location';
  static const initialStateSelectionKey = 'initial_state_selection_completed';
  late bool _initialStateSelectionCompleted;
  bool isRestoringLocation = true;
  bool get requiresInitialStateSelection =>
      _preferences != null && !_initialStateSelectionCompleted;
  Future<void> _pendingSave = Future.value();
  final VillageDirectoryProvider directory;
  List<TouristListing> _items = const [];
  List<TouristListing> get items => _items;
  String _query = '';
  String get query => _query;
  int _searchPages = 0;
  ExploreTab _exploreTab = ExploreTab.experience;
  ExploreTab get exploreTab => _exploreTab;
  final _explorePages = <ExploreTab, TouristCatalogPage>{};
  final _exploreRequests = <ExploreTab, Future<TouristCatalogPage>>{};
  String? _exploreScope;
  int _exploreRevision = 0;
  String get _currentExploreScope =>
      jsonEncode({..._locationFilters, 'sort': _sort});
  Map<ExploreTab, int> get exploreTotals =>
      _exploreScope == _currentExploreScope
      ? {
          for (final entry in _explorePages.entries)
            entry.key: entry.value.total,
        }
      : const {};
  bool get _isExploreFeed => _searchPages == 0 && _defaultFeed;
  bool get _defaultFeed =>
      _query.isEmpty &&
      _module == null &&
      _category == null &&
      _community == null;
  String? _module;
  String? get module => _module;
  String? _category;
  String? get category => _category;
  String? _community;
  String? get community => _community;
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
  final _nearbySections = {
    'attractions': NearbyListingsState(),
    'offerings': NearbyListingsState(),
  };
  NearbyListingsState nearbyListings(String module) =>
      _nearbySections[module] ?? (throw ArgumentError.value(module, 'module'));
  List<TouristListing> get attractions => nearbyListings('attractions').items;
  int get attractionsTotal => nearbyListings('attractions').total;
  bool get isLoadingAttractions => nearbyListings('attractions').isLoading;
  String? get attractionsError => nearbyListings('attractions').error;
  List<AppBanner> banners = const [];
  bool isLoadingBanners = false;
  String? bannersError;
  bool _bannersLoaded = false;
  bool _bannersEnabled = false;
  int? _bannersStateId;
  int _bannersRevision = 0;
  Future<void>? _bannersRequest;

  Map<String, dynamic> get filters => {
    if (_isExploreFeed) 'explore_tab': _exploreTab.name,
    if (_query.isNotEmpty) 'q': _query,
    if (_module != null) 'module': _module,
    if (_category != null) 'category': _category,
    if (_community != null) 'community': _community,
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
    if (directory.state != null) _initialStateSelectionCompleted = true;
    isRestoringLocation = false;
    _notify();
    if (!_disposed) {
      await Future.wait([refresh(), if (_bannersEnabled) loadBanners()]);
    }
  }

  Future<void> completeInitialStateSelection(String id) async {
    if (!directory.states.any((state) => state.id == id)) {
      throw ArgumentError.value(id, 'state');
    }
    await selectState(id);
    await _pendingSave;
    final saved = await _preferences?.setString(
      locationPreferenceKey,
      _locationJson,
    );
    if (saved == false) throw StateError('Could not save the selected state.');
    final completed = await _preferences?.setBool(
      initialStateSelectionKey,
      true,
    );
    if (completed == false) {
      throw StateError('Could not save the selected state.');
    }
    _initialStateSelectionCompleted = true;
    _notify();
  }

  Future<void> enterSearch() async {
    if (_disposed) return;
    _searchPages++;
    if (_searchPages == 1 && _defaultFeed) await refresh();
  }

  Future<void> leaveSearch() async {
    if (_disposed || _searchPages == 0) return;
    _searchPages--;
    if (_isExploreFeed) await refresh(force: false);
  }

  Future<void> selectExploreTab(ExploreTab tab) {
    if (_exploreTab == tab) return Future.value();
    _exploreTab = tab;
    return refresh(force: false);
  }

  Future<void> setQuery(String value) {
    _query = value.trim();
    return refresh();
  }

  Future<void> setModule(String? value) {
    if (value != null && !touristListingModules.containsKey(value)) {
      throw ArgumentError.value(value, 'module');
    }
    if (_module != value) {
      _category = null;
      _community = null;
    }
    _module = value;
    return refresh();
  }

  Future<void> browseCategory(
    String? module,
    String category, {
    String query = '',
  }) {
    if (module != null && !touristListingModules.containsKey(module)) {
      throw ArgumentError.value(module, 'module');
    }
    _query = query.trim();
    _module = module;
    _category = category;
    _community = null;
    return refresh();
  }

  Future<void> clearCategory() {
    _category = null;
    return refresh();
  }

  Future<void> browseCommunity(String community, {String query = ''}) {
    _query = query.trim();
    _module = 'tours';
    _category = null;
    _community = community;
    return refresh();
  }

  Future<void> clearCommunity() {
    _community = null;
    return refresh();
  }

  Future<void> setSort(String value) {
    if (!['newest', 'name'].contains(value)) throw ArgumentError.value(value);
    _sort = value;
    return refresh();
  }

  Future<void> selectState(String id) async {
    final locations = directory.selectState(id);
    await Future.wait([
      locations,
      refresh(),
      if (_bannersEnabled) loadBanners(),
    ]);
    _saveLocation();
    await Future.wait([
      for (final entry in _nearbySections.entries)
        if (entry.value._enabled) loadNearbyListings(entry.key),
    ]);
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
    _category = null;
    _community = null;
    directory.selectVillage(id);
    _saveLocation();
    return refresh();
  }

  Future<void> reset() async {
    _query = '';
    _module = null;
    _category = null;
    _community = null;
    _sort = 'newest';
    directory.selectDistrict(null);
    _saveLocation();
    await refresh();
  }

  Future<void> refresh({bool force = true}) async {
    if (_disposed) return;
    final revision = ++_revision;
    final tab = _isExploreFeed ? _exploreTab : null;
    if (tab != null) {
      final scope = _currentExploreScope;
      if (force || scope != _exploreScope) {
        _exploreRevision++;
        _exploreScope = scope;
        _explorePages.clear();
        _exploreRequests.clear();
      }
      for (final other in ExploreTab.values) {
        if (other != tab) unawaited(_prefetchExploreTab(other));
      }
      if (_explorePages[tab] case final page?) {
        _showPage(page);
        isLoading = false;
        isLoadingMore = false;
        error = null;
        _notify();
        return;
      }
    }
    isLoading = true;
    isLoadingMore = false;
    error = null;
    _items = const [];
    total = 0;
    _page = 0;
    for (final entry in _nearbySections.entries) {
      if (entry.value._enabled) unawaited(loadNearbyListings(entry.key));
    }
    _notify();
    try {
      final result = tab == null
          ? await _repository.fetchListings(filters: filters)
          : await _loadExploreTab(tab);
      if (_disposed || revision != _revision) return;
      _showPage(result);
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

  void _showPage(TouristCatalogPage page) {
    _items = List.unmodifiable(page.items);
    total = page.total;
    _page = page.page;
    _lastPage = page.lastPage;
  }

  Future<void> _prefetchExploreTab(ExploreTab tab) async {
    try {
      await _loadExploreTab(tab);
    } catch (_) {
      // A failed background tab can be retried when it is selected.
    }
  }

  Future<TouristCatalogPage> _loadExploreTab(ExploreTab tab) {
    if (_explorePages[tab] case final page?) return Future.value(page);
    return _exploreRequests[tab] ??= _fetchExploreTab(tab, _exploreRevision);
  }

  Future<TouristCatalogPage> _fetchExploreTab(
    ExploreTab tab,
    int revision,
  ) async {
    try {
      final page = await _repository.fetchListings(
        filters: {..._locationFilters, 'sort': _sort, 'explore_tab': tab.name},
      );
      if (!_disposed && revision == _exploreRevision) {
        _explorePages[tab] = page;
        _notify();
      }
      return page;
    } finally {
      if (revision == _exploreRevision) _exploreRequests.remove(tab);
    }
  }

  Future<void> refreshDiscovery() => Future.wait([
    refresh(),
    loadAttractions(force: true),
    loadNearbyListings('offerings', force: true),
    loadBanners(force: true),
  ]);

  Future<void> loadBanners({bool force = false}) {
    if (_disposed) return Future.value();
    _bannersEnabled = true;
    if (_started && isRestoringLocation) return Future.value();
    final stateId = directory.state?.databaseId;
    if (_bannersStateId != stateId) {
      _bannersStateId = stateId;
      _bannersRevision++;
      _bannersLoaded = false;
      _bannersRequest = null;
      isLoadingBanners = false;
      banners = const [];
      bannersError = null;
    }
    if (isLoadingBanners) return _bannersRequest ?? Future.value();
    if (_bannersLoaded && !force) return Future.value();
    return _bannersRequest = _fetchBanners(stateId, ++_bannersRevision);
  }

  Future<void> _fetchBanners(int? stateId, int revision) async {
    isLoadingBanners = true;
    bannersError = null;
    _notify();
    try {
      final result = await _repository.fetchBanners(stateId: stateId);
      if (_disposed || revision != _bannersRevision) return;
      banners = List.unmodifiable(result);
      _bannersLoaded = true;
    } catch (_) {
      if (!_disposed && revision == _bannersRevision) {
        bannersError = 'Could not load banners.';
      }
    } finally {
      if (!_disposed && revision == _bannersRevision) {
        isLoadingBanners = false;
        _notify();
      }
    }
  }

  void _directoryChanged() {
    if (_bannersEnabled &&
        !isRestoringLocation &&
        _bannersStateId != directory.state?.databaseId) {
      unawaited(loadBanners());
    }
    _notify();
  }

  Future<void> loadAttractions({bool force = false}) =>
      loadNearbyListings('attractions', force: force);

  Future<void> loadNearbyListings(String module, {bool force = false}) {
    final section = nearbyListings(module);
    section._enabled = true;
    if (_disposed || !_started) return Future.value();
    final location = _locationFilters;
    if (location.isEmpty || directory.isLoading) {
      section._revision++;
      section._scope = null;
      section.items = const [];
      section.total = 0;
      section.error = null;
      section.isLoading = location.isNotEmpty && directory.isLoading;
      _notify();
      return Future.value();
    }
    final scope = jsonEncode(location);
    if (scope == section._scope && (!force || section.isLoading)) {
      return section._request ?? Future.value();
    }
    section._scope = scope;
    return section._request = _fetchNearbyListings(
      module,
      location,
      ++section._revision,
    );
  }

  Future<void> _fetchNearbyListings(
    String module,
    Map<String, dynamic> location,
    int revision,
  ) async {
    final section = nearbyListings(module);
    section.isLoading = true;
    section.error = null;
    section.items = const [];
    section.total = 0;
    _notify();
    try {
      final result = await _repository.fetchListings(
        filters: {...location, 'module': module, 'sort': 'newest'},
      );
      if (_disposed || revision != section._revision) return;
      section.items = List.unmodifiable(
        result.items.where((item) => item.module == module).take(6),
      );
      section.total = result.total;
    } catch (_) {
      if (!_disposed && revision == section._revision) {
        section.error = 'Could not load $module. Please try again.';
      }
    } finally {
      if (!_disposed && revision == section._revision) {
        section.isLoading = false;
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
      if (_isExploreFeed) {
        _explorePages[_exploreTab] = (
          items: _items,
          page: _page,
          lastPage: _lastPage,
          total: total,
        );
      }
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

  String get _locationJson => jsonEncode({
    'state': directory.state?.id,
    'district': directory.district,
    'village': directory.village?.id,
  });

  void _saveLocation() {
    final value = _locationJson;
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
    _exploreRevision++;
    _explorePages.clear();
    _exploreRequests.clear();
    for (final section in _nearbySections.values) {
      section._revision++;
    }
    directory.removeListener(_directoryChanged);
    directory.dispose();
    super.dispose();
  }
}

class NearbyListingsState {
  List<TouristListing> items = const [];
  int total = 0;
  bool isLoading = false;
  String? error;
  bool _enabled = false;
  String? _scope;
  int _revision = 0;
  Future<void>? _request;
}

import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:setu/data/tourist_catalog_repository.dart';
import 'package:setu/models/listing_coordinates.dart';
import 'package:setu/models/tourist_listing.dart';
import 'package:setu/providers/tourist_catalog_provider.dart';
import 'package:setu/service/listing_device_location.dart';

import 'helpers/content_test_helpers.dart';
import 'helpers/fake_location_repository.dart';
import 'helpers/fake_tourist_catalog_repository.dart';

class _DeviceLocation extends ListingDeviceLocation {
  _DeviceLocation(this.read);
  final Future<ListingCoordinates> Function() read;
  int calls = 0;

  @override
  Future<ListingCoordinates> current({bool automatic = false}) {
    calls++;
    return read();
  }
}

TouristCatalogProvider _provider(
  FakeTouristCatalogRepository repository,
  _DeviceLocation location,
) => TouristCatalogProvider(
  repository,
  FakeLocationRepository(states: [contentState], villages: contentVillages),
  deviceLocation: location,
);

TouristCatalogPage _page(String module, {int page = 1, bool empty = false}) => (
  items: empty
      ? const []
      : [
          TouristListing(
            id: page,
            module: module,
            name: 'Nearby $module',
            distanceKm: 2.3,
          ),
        ],
  page: page,
  lastPage: empty ? 1 : 2,
  total: empty ? 0 : 2,
);

void main() {
  test('Near me refreshes every Explore tab, its cached pages and distance pagination', () async {
    final repository = FakeTouristCatalogRepository();
    final location = _DeviceLocation(
      () async => const ListingCoordinates(23.6, 85.3),
    );
    final provider = _provider(repository, location);
    addTearDown(provider.dispose);
    await provider.start();
    await provider.selectState('odisha');
    await provider.selectVillage('41');
    repository.loader = (filters, page) async {
      final module = switch (filters['explore_tab']) {
        'accommodation' => 'accommodations',
        'events' => 'events',
        _ => 'tours',
      };
      return (
        items: [
          TouristListing(
            id: page,
            module: module,
            name: filters['latitude'] == null ? 'Regional' : 'Nearby',
            distanceKm: filters['latitude'] == null ? null : 1.2,
          ),
        ],
        page: page,
        lastPage: 2,
        total: 2,
      );
    };
    repository.calls.clear();
    await provider.useCurrentLocation();
    expect(repository.calls.map((call) => call['explore_tab']).toSet(), {
      'experience',
      'accommodation',
      'events',
    });
    expect(provider.items.single.name, 'Nearby');
    expect(provider.sort, 'nearest');
    final requests = repository.calls.length;
    await provider.selectExploreTab(ExploreTab.accommodation);
    expect(provider.items.single.module, 'accommodations');
    expect(repository.calls.length, requests);
    await provider.loadMore();
    expect(provider.items, hasLength(2));
    expect(repository.calls.last, containsPair('latitude', 23.6));
    expect(repository.calls.last, containsPair('explore_tab', 'accommodation'));
    expect(repository.calls.last.containsKey('village_id'), isFalse);
    await provider.selectExploreTab(ExploreTab.events);
    expect(provider.items.single.module, 'events');
    await provider.setSort('name');
    expect(provider.filters['sort'], 'name');
    expect(provider.filters['radius_km'], 50);
    await provider.useSelectedArea();
    expect(provider.items.single.name, 'Regional');
    expect(provider.items.single.distanceKm, isNull);
    expect(provider.filters['village_id'], '41');
    await provider.selectExploreTab(ExploreTab.accommodation);
    expect(provider.items.single.name, 'Regional');
    expect(provider.items, hasLength(1));
    expect(location.calls, 1);
  });

  test('Explore fallbacks are per tab, preserve regional pagination and reset on refresh', () async {
    final repository = FakeTouristCatalogRepository();
    final provider = _provider(
      repository,
      _DeviceLocation(() async => const ListingCoordinates(23.6, 85.3)),
    );
    addTearDown(provider.dispose);
    await provider.start();
    await provider.selectState('odisha');
    var accommodationNearby = false;
    repository.loader = (filters, page) async {
      final tab = filters['explore_tab'];
      final nearby = filters['latitude'] != null;
      final empty =
          tab == 'events' ||
          (tab == 'accommodation' && nearby && !accommodationNearby);
      return (
        items: empty
            ? const <TouristListing>[]
            : [
                TouristListing(
                  id: page,
                  module: tab == 'accommodation' ? 'accommodations' : 'tours',
                  name: nearby ? 'Nearby' : 'Regional',
                  distanceKm: nearby ? 1.2 : null,
                ),
              ],
        page: page,
        lastPage: empty ? 1 : 2,
        total: empty ? 0 : 2,
      );
    };
    await provider.useCurrentLocation();
    expect(provider.isExploreRegionalFallback, isFalse);
    await provider.selectExploreTab(ExploreTab.accommodation);
    expect(provider.isExploreRegionalFallback, isTrue);
    expect(provider.items.single.name, 'Regional');
    expect(provider.filters.containsKey('latitude'), isFalse);
    await provider.loadMore();
    expect(provider.items, hasLength(2));
    expect(repository.calls.last['page'], 2);
    expect(repository.calls.last.containsKey('latitude'), isFalse);
    await provider.selectExploreTab(ExploreTab.events);
    expect(provider.isExploreRegionalFallback, isTrue);
    expect(provider.items, isEmpty);
    await provider.selectExploreTab(ExploreTab.experience);
    expect(provider.isExploreRegionalFallback, isFalse);
    expect(provider.items.single.name, 'Nearby');
    expect(provider.filters['latitude'], 23.6);
    accommodationNearby = true;
    await provider.refresh();
    await provider.selectExploreTab(ExploreTab.accommodation);
    expect(provider.isExploreRegionalFallback, isFalse);
    expect(provider.items.single.name, 'Nearby');
    expect(provider.items, hasLength(1));
  });

  test(
    'late GPS Explore responses cannot replace a newly selected regional mode',
    () async {
      final repository = FakeTouristCatalogRepository();
      final provider = _provider(
        repository,
        _DeviceLocation(() async => const ListingCoordinates(23.6, 85.3)),
      );
      addTearDown(provider.dispose);
      await provider.start();
      await provider.selectState('odisha');
      final pending = Completer<TouristCatalogPage>();
      repository.loader = (filters, page) => filters['latitude'] != null
          ? pending.future
          : Future.value((
              items: const [
                TouristListing(id: 9, module: 'tours', name: 'Regional'),
              ],
              page: 1,
              lastPage: 1,
              total: 1,
            ));
      final gps = provider.useCurrentLocation();
      await Future<void>.delayed(Duration.zero);
      await provider.useSelectedArea();
      pending.complete(_page('tours'));
      await gps;
      expect(provider.nearMe, isFalse);
      expect(provider.items.single.name, 'Regional');
      expect(provider.isExploreRegionalFallback, isFalse);
      await provider.selectExploreTab(ExploreTab.accommodation);
      expect(provider.items.single.name, 'Regional');
    },
  );

  test(
    'Near me requires a selected state and never prompts GPS without one',
    () async {
      final location = _DeviceLocation(
        () async => const ListingCoordinates(23, 85),
      );
      final provider = _provider(FakeTouristCatalogRepository(), location);
      addTearDown(provider.dispose);
      await provider.start();
      await provider.useCurrentLocation();
      expect(location.calls, 0);
      expect(provider.locationError, 'Choose a state before using Near me.');
    },
  );

  test(
    'a nearby API error stays retryable and is not mistaken for an empty area',
    () async {
      final repository = FakeTouristCatalogRepository();
      final provider = _provider(
        repository,
        _DeviceLocation(() async => const ListingCoordinates(23, 85)),
      );
      addTearDown(provider.dispose);
      await provider.start();
      await provider.selectState('odisha');
      await provider.loadAttractions();
      repository.calls.clear();
      repository.loader = (_, _) async => throw Exception('Offline');
      await provider.useCurrentLocation();
      expect(provider.nearMe, isTrue);
      expect(provider.attractionsError, contains('try again'));
      expect(
        provider.nearbyListings('attractions').isRegionalFallback,
        isFalse,
      );
      expect(
        repository.calls.where((call) => call['module'] == 'attractions'),
        hasLength(1),
      );
      repository.loader = (_, _) async => _page('attractions');
      await provider.loadAttractions(force: true);
      expect(provider.attractionsError, isNull);
      expect(provider.attractions.single.distanceKm, 2.3);
    },
  );

  test('manual GPS capture retains state, distance and pagination', () async {
    final repository = FakeTouristCatalogRepository();
    final location = _DeviceLocation(
      () async => const ListingCoordinates(0, 85),
    );
    final provider = _provider(repository, location);
    addTearDown(provider.dispose);
    await provider.start();
    await provider.selectState('odisha');
    await provider.selectVillage('41');
    await provider.loadAttractions();
    await provider.loadNearbyListings('offerings');
    expect(location.calls, 0);
    repository.loader = (filters, page) async =>
        _page(filters['module'] as String? ?? 'tours', page: page);
    repository.calls.clear();
    await provider.useCurrentLocation();
    expect(location.calls, 1);
    expect(provider.nearMe, isTrue);
    expect(provider.directory.village?.id, '41');
    expect(repository.calls, hasLength(5));
    for (final call in repository.calls) {
      expect(call, containsPair('latitude', 0.0));
      expect(call, containsPair('longitude', 85.0));
      expect(call, containsPair('state_id', 21));
      expect(call, containsPair('radius_km', 50));
      expect(call, containsPair('sort', 'nearest'));
      expect(call.containsKey('village_id'), isFalse);
    }
    expect(provider.filters.containsKey('latitude'), isTrue);
    await provider.enterSearch(nearMe: true, module: 'attractions');
    expect(provider.sort, 'nearest');
    expect(provider.filters['module'], 'attractions');
    await provider.loadMore();
    expect(provider.items.map((item) => item.id), [1, 2]);
    expect(repository.calls.last, containsPair('page', 2));
    expect(repository.calls.last, containsPair('sort', 'nearest'));
    await provider.refresh();
    expect(repository.calls.last['latitude'], 0);
    expect(location.calls, 1);
    await provider.setSort('name');
    expect(provider.filters.containsKey('latitude'), isTrue);
    expect(provider.sort, 'name');
    await provider.setSort('nearest');
    expect(provider.filters['radius_km'], 50);
    await provider.leaveSearch();
    await provider.enterSearch();
    expect(provider.filters.containsKey('latitude'), isFalse);
    await provider.useSelectedArea();
    expect(provider.nearMe, isFalse);
    expect(provider.filters['village_id'], '41');
    expect(location.calls, 1);
  });

  test(
    'empty nearby section falls back independently to its selected area',
    () async {
      final repository = FakeTouristCatalogRepository();
      final provider = _provider(
        repository,
        _DeviceLocation(() async => const ListingCoordinates(23, 85)),
      );
      addTearDown(provider.dispose);
      await provider.start();
      await provider.selectState('odisha');
      await provider.loadAttractions();
      await provider.loadNearbyListings('offerings');
      repository.loader = (filters, page) async {
        final module = filters['module'] as String? ?? 'tours';
        if (module == 'attractions' && filters['sort'] == 'nearest') {
          return _page(module, empty: true);
        }
        return _page(module);
      };
      await provider.useCurrentLocation();
      expect(provider.nearbyListings('attractions').isRegionalFallback, isTrue);
      expect(provider.nearbyListings('offerings').isRegionalFallback, isFalse);
      expect(provider.attractions, isNotEmpty);
      expect(
        repository.calls.lastWhere(
          (call) => call['module'] == 'attractions',
        )['sort'],
        'newest',
      );
      await provider.enterSearch();
      await provider.setModule('attractions');
      expect(provider.filters.containsKey('latitude'), isFalse);
    },
  );

  test(
    'denied, disabled, timed out and invalid GPS retain area browsing',
    () async {
      for (final failure in [
        StateError('Denied'),
        StateError('Disabled'),
        TimeoutException('GPS'),
        null,
      ]) {
        final repository = FakeTouristCatalogRepository();
        final location = _DeviceLocation(() async {
          if (failure != null) throw failure;
          return const ListingCoordinates(double.nan, 85);
        });
        final provider = _provider(repository, location);
        await provider.start();
        await provider.selectState('odisha');
        await provider.loadAttractions();
        final items = provider.attractions;
        final calls = repository.calls.length;
        await provider.useCurrentLocation();
        expect(provider.nearMe, isFalse);
        expect(provider.isFindingLocation, isFalse);
        expect(provider.locationError, contains('selected area'));
        expect(provider.attractions, items);
        expect(repository.calls.length, calls);
        provider.dispose();
      }
    },
  );

  test('area selection and disposal ignore late GPS responses', () async {
    final pending = Completer<ListingCoordinates>();
    final provider = _provider(
      FakeTouristCatalogRepository(),
      _DeviceLocation(() => pending.future),
    );
    await provider.start();
    await provider.selectState('odisha');
    final request = provider.useCurrentLocation();
    expect(provider.isFindingLocation, isTrue);
    await provider.selectDistrict('42');
    pending.complete(const ListingCoordinates(23, 85));
    await request;
    expect(provider.nearMe, isFalse);
    expect(provider.isFindingLocation, isFalse);
    provider.dispose();

    final late = Completer<ListingCoordinates>();
    final disposed = _provider(
      FakeTouristCatalogRepository(),
      _DeviceLocation(() => late.future),
    );
    await disposed.start();
    await disposed.selectState('odisha');
    final afterDispose = disposed.useCurrentLocation();
    disposed.dispose();
    late.complete(const ListingCoordinates(23, 85));
    await afterDispose;
    expect(disposed.nearMe, isFalse);
  });

  test(
    'switching back to selected area ignores an old nearby API response',
    () async {
      final repository = FakeTouristCatalogRepository();
      final provider = _provider(
        repository,
        _DeviceLocation(() async => const ListingCoordinates(23, 85)),
      );
      addTearDown(provider.dispose);
      await provider.start();
      await provider.selectState('odisha');
      await provider.loadAttractions();
      final pending = Completer<TouristCatalogPage>();
      repository.loader = (filters, page) => filters['sort'] == 'nearest'
          ? pending.future
          : Future.value(_page('attractions', empty: true));
      final request = provider.useCurrentLocation();
      await Future<void>.delayed(Duration.zero);
      await provider.useSelectedArea();
      pending.complete(_page('attractions'));
      await request;
      expect(provider.nearMe, isFalse);
      expect(provider.attractions, isEmpty);
      expect(
        provider.nearbyListings('attractions').isRegionalFallback,
        isFalse,
      );
    },
  );
}

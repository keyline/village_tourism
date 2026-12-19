import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:setu/data/demo_locations.dart';
import 'package:setu/data/tourist_catalog_repository.dart';
import 'package:setu/models/tourist_listing.dart';
import 'package:setu/models/village.dart';
import 'package:setu/providers/tourist_catalog_provider.dart';

import 'helpers/content_test_helpers.dart';
import 'helpers/fake_location_repository.dart';
import 'helpers/fake_tourist_catalog_repository.dart';

TouristCatalogProvider catalogProvider(
  FakeTouristCatalogRepository repository,
) => TouristCatalogProvider(
  repository,
  FakeLocationRepository(states: [contentState], villages: contentVillages),
);

void main() {
  test('all districts includes only the selected state and supports village browsing', () async {
    const baripada = Village(
      id: '43',
      name: 'Baripada',
      state: contentState,
      district: 'Mayurbhanj',
      stateId: 21,
      districtId: 43,
      image: '',
      description: '',
    );
    final repository = FakeTouristCatalogRepository();
    final provider = TouristCatalogProvider(
      repository,
      FakeLocationRepository(
        states: [contentState, jharkhandState],
        villages: [...contentVillages, baripada, amadubiVillage],
      ),
    );
    addTearDown(provider.dispose);
    await provider.start();
    await provider.selectState('odisha');
    expect(provider.directory.district, isNull);
    expect(provider.directory.villages, [...contentVillages, baripada]);
    expect(provider.directory.canSelectVillage, isTrue);
    await provider.browseVillage(baripada.id);
    expect(provider.directory.village, baripada);
    expect(provider.filters['state_id'], 21);
    expect(provider.filters['village_id'], '43');
    await provider.selectDistrict('42');
    expect(provider.directory.villages, contentVillages);
    expect(provider.directory.village, isNull);
    await provider.selectDistrict(null);
    await provider.directory.refresh();
    expect(provider.directory.district, isNull);
    expect(provider.directory.villages, [...contentVillages, baripada]);
    expect(provider.filters.containsKey('district_id'), isFalse);
    expect(provider.filters.containsKey('village_id'), isFalse);
    await provider.selectDistrict('43');
    expect(provider.directory.villages, [baripada]);
    await provider.selectState('jharkhand');
    expect(provider.directory.villages, [amadubiVillage]);
    provider.directory.selectVillage(baripada.id);
    expect(provider.directory.village, isNull);
    await provider.selectState('');
    expect(provider.directory.villages, isEmpty);
    expect(provider.directory.canSelectVillage, isFalse);
  });

  test('discovery excludes attractions and offerings while search and module browsing retain them', () async {
    final repository = FakeTouristCatalogRepository()..pageSize = 2;
    final provider = catalogProvider(repository);
    addTearDown(provider.dispose);
    await provider.start();
    expect(provider.total, 2);
    while (provider.hasMore) {
      await provider.loadMore();
    }
    expect(provider.items, hasLength(2));
    expect(provider.items.any((item) => item.module == 'attractions'), isFalse);
    expect(
      repository.calls.every(
        (call) => call['explore_tab'] != null && call['module'] == null,
      ),
      isTrue,
    );
    await provider.enterSearch();
    expect(provider.total, 6);
    expect(provider.filters.containsKey('explore_tab'), isFalse);
    await provider.enterSearch();
    await provider.leaveSearch();
    expect(provider.total, 6);
    await provider.leaveSearch();
    expect(provider.total, 2);
    expect(provider.filters['explore_tab'], 'experience');
    await provider.setModule('attractions');
    expect(provider.items.single.module, 'attractions');
    expect(provider.total, 1);
    await provider.setModule(null);
    await provider.setQuery('heritage');
    expect(provider.filters.containsKey('explore_tab'), isFalse);
    expect(provider.items.any((item) => item.module == 'attractions'), isTrue);
  });

  test(
    'nearby attractions use the selected area independently of search',
    () async {
      final repository = FakeTouristCatalogRepository();
      final provider = catalogProvider(repository);
      addTearDown(provider.dispose);
      await provider.start();
      await provider.loadAttractions();
      expect(repository.calls, hasLength(3));
      expect(provider.attractions, isEmpty);
      await provider.selectState('odisha');
      await provider.selectDistrict('42');
      await provider.loadAttractions();
      expect(provider.attractions.single.name, 'Heritage hill');
      final before = repository.calls
          .where((call) => call['module'] == 'attractions')
          .length;
      await provider.setQuery('craft');
      await provider.setModule('tours');
      await provider.setSort('name');
      expect(provider.attractions.single.name, 'Heritage hill');
      expect(
        repository.calls.where((call) => call['module'] == 'attractions'),
        hasLength(before),
      );
      await provider.refreshDiscovery();
      final nearby = repository.calls.where(
        (call) => call['module'] == 'attractions',
      );
      expect(nearby, hasLength(before + 1));
      expect(nearby.last, {
        'state_id': 21,
        'district_id': '42',
        'module': 'attractions',
        'sort': 'newest',
        'page': 1,
      });
      await provider.reset();
      expect(provider.attractions.single.name, 'Heritage hill');
      expect(provider.attractionsTotal, 1);
      expect(provider.directory.state?.id, 'odisha');
      expect(provider.directory.district, isNull);
    },
  );

  test(
    'an old area cannot replace attractions for a newly selected village',
    () async {
      final repository = FakeTouristCatalogRepository();
      final provider = catalogProvider(repository);
      addTearDown(provider.dispose);
      await provider.start();
      await provider.selectState('odisha');
      await provider.selectDistrict('42');
      await provider.loadAttractions();
      final pending = Completer<TouristCatalogPage>();
      repository.loader = (filters, _) async {
        if (filters['module'] == 'attractions' &&
            filters['village_id'] == '41') {
          return pending.future;
        }
        return (items: <TouristListing>[], page: 1, lastPage: 1, total: 0);
      };
      await provider.selectVillage('41');
      final previous = provider.loadAttractions();
      expect(provider.attractions, isEmpty);
      expect(provider.isLoadingAttractions, isTrue);
      await provider.selectVillage('42');
      await provider.loadAttractions();
      pending.complete((
        items: [catalogFixtures[1]],
        page: 1,
        lastPage: 1,
        total: 1,
      ));
      await previous;
      expect(provider.directory.village!.name, 'Jeypore');
      expect(provider.attractions, isEmpty);
      expect(provider.isLoadingAttractions, isFalse);
    },
  );

  test('attraction errors retry independently and ignore completion after disposal', () async {
    final repository = FakeTouristCatalogRepository();
    final provider = catalogProvider(repository);
    await provider.start();
    await provider.selectState('odisha');
    repository.loader = (_, _) async => throw Exception('Offline');
    await provider.loadAttractions();
    expect(provider.attractionsError, isNotNull);
    expect(provider.items, hasLength(2));
    repository.loader = null;
    await provider.loadAttractions(force: true);
    expect(provider.attractionsError, isNull);
    expect(provider.attractions.single.module, 'attractions');
    final pending = Completer<TouristCatalogPage>();
    repository.loader = (_, _) => pending.future;
    final request = provider.loadAttractions(force: true);
    provider.dispose();
    pending.complete((
      items: [catalogFixtures[1]],
      page: 1,
      lastPage: 1,
      total: 1,
    ));
    await request;
    expect(provider.attractions, isEmpty);
  });

  test(
    'location, module and keyword filters reach the server together',
    () async {
      final repository = FakeTouristCatalogRepository();
      final provider = catalogProvider(repository);
      addTearDown(provider.dispose);
      await provider.start();
      expect(provider.items, hasLength(2));
      await provider.selectState(contentState.id);
      await provider.selectDistrict('42');
      await provider.selectVillage('41');
      await provider.setModule('tours');
      await provider.setQuery('craft');
      expect(repository.calls.last, {
        'state_id': 21,
        'district_id': '42',
        'village_id': '41',
        'module': 'tours',
        'q': 'craft',
        'sort': 'newest',
        'page': 1,
      });
      expect(provider.items.single.key, 'tours:1');
      await provider.selectState('');
      expect(provider.filters.keys, isNot(contains('district_id')));
      expect(provider.filters.keys, isNot(contains('village_id')));
      await provider.reset();
      expect(provider.items, hasLength(2));
      expect(provider.filters, {'explore_tab': 'experience', 'sort': 'newest'});
    },
  );

  test(
    'pagination keeps module identities separate and retries a failed page',
    () async {
      final repository = FakeTouristCatalogRepository()..pageSize = 1;
      final provider = catalogProvider(repository);
      addTearDown(provider.dispose);
      await provider.start();
      expect(provider.items, hasLength(1));
      repository.loader = (_, _) async => throw Exception('Offline');
      await provider.loadMore();
      expect(provider.items, hasLength(1));
      expect(provider.error, isNotNull);
      repository.loader = null;
      await provider.loadMore();
      await provider.loadMore();
      expect(
        provider.items.map((listing) => listing.key).toSet(),
        hasLength(2),
      );
      expect(provider.hasMore, isFalse);
      repository.listings = [];
      await provider.refresh();
      expect(provider.items, isEmpty);
      expect(provider.total, 0);
    },
  );

  test('late search results cannot replace the newest filter', () async {
    final repository = FakeTouristCatalogRepository();
    final pending = Completer<TouristCatalogPage>();
    repository.loader = (filters, _) => filters['q'] == 'old'
        ? pending.future
        : Future.value((
            items: <TouristListing>[],
            page: 1,
            lastPage: 1,
            total: 0,
          ));
    final provider = catalogProvider(repository);
    addTearDown(provider.dispose);
    final old = provider.setQuery('old');
    await provider.setQuery('new');
    pending.complete((items: catalogFixtures, page: 1, lastPage: 1, total: 6));
    await old;
    expect(provider.query, 'new');
    expect(provider.items, isEmpty);
    expect(provider.isLoading, isFalse);
  });

  test('a late page cannot append records after changing module', () async {
    final repository = FakeTouristCatalogRepository()..pageSize = 1;
    final provider = catalogProvider(repository);
    addTearDown(provider.dispose);
    await provider.start();
    final pending = Completer<TouristCatalogPage>();
    repository.loader = (_, page) => page == 2
        ? pending.future
        : Future.value((
            items: [catalogFixtures.last],
            page: 1,
            lastPage: 1,
            total: 1,
          ));
    final page = provider.loadMore();
    await provider.setModule('local-businesses');
    pending.complete((
      items: [catalogFixtures[1]],
      page: 2,
      lastPage: 6,
      total: 6,
    ));
    await page;
    expect(provider.items.single.module, 'local-businesses');
    expect(provider.isLoadingMore, isFalse);
  });

  test(
    'network failure clears a refreshed feed and dispose ignores completion',
    () async {
      final repository = FakeTouristCatalogRepository();
      final provider = catalogProvider(repository);
      await provider.start();
      repository.loader = (_, _) async => throw Exception('Offline');
      await provider.refresh();
      expect(provider.items, isEmpty);
      expect(provider.error, isNotNull);
      final pending = Completer<TouristCatalogPage>();
      repository.loader = (_, _) => pending.future;
      final refresh = provider.refresh();
      provider.dispose();
      pending.complete((
        items: catalogFixtures,
        page: 1,
        lastPage: 1,
        total: 6,
      ));
      await refresh;
      expect(provider.items, isEmpty);
    },
  );
}

import 'helpers/fake_villager_repository.dart';

import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:setu/data/demo_locations.dart';
import 'package:setu/models/village.dart';
import 'package:setu/models/tourism_district.dart';
import 'package:setu/models/villager_registration.dart';
import 'package:setu/providers/village_directory_provider.dart';

import 'helpers/fake_location_repository.dart';

void main() {
  late FakeLocationRepository repository;
  late VillageDirectoryProvider directory;
  setUp(() {
    repository = FakeLocationRepository();
    directory = VillageDirectoryProvider(repository);
  });
  tearDown(() {
    directory.dispose();
    repository.close();
  });

  test(
    'districts and villages load together and restore selection atomically',
    () async {
      final districts = Completer<List<TourismDistrict>>();
      final villages = Completer<List<Village>>();
      var villagesStarted = false;
      repository.districtsLoader = (_) => districts.future;
      repository.villagesLoader = (_) {
        villagesStarted = true;
        return villages.future;
      };
      final loading = directory.load(
        stateId: 'odisha',
        villageId: pipiliVillage.id,
      );
      await Future<void>.delayed(Duration.zero);
      expect(villagesStarted, isTrue);
      expect(directory.isLoading, isTrue);
      villages.complete([pipiliVillage]);
      await Future<void>.delayed(Duration.zero);
      expect(directory.canSelectVillage, isFalse);
      expect(directory.village, isNull);
      districts.complete([const TourismDistrict(id: 'Puri', name: 'Puri')]);
      await loading;
      expect(directory.isLoading, isFalse);
      expect(directory.district, 'Puri');
      expect(directory.village, pipiliVillage);
    },
  );

  test(
    'a failed concurrent district request cannot publish partial village data',
    () async {
      repository.districtsLoader = (_) async => throw StateError('Offline');
      final villages = Completer<List<Village>>();
      repository.villagesLoader = (_) => villages.future;
      final loading = directory.load(stateId: 'odisha');
      await Future<void>.delayed(Duration.zero);
      villages.complete([pipiliVillage]);
      await loading;
      expect(directory.isLoading, isFalse);
      expect(directory.canSelectVillage, isFalse);
      expect(directory.villages, isEmpty);
      expect(directory.error, isNotNull);
      repository.districtsLoader = null;
      repository.villagesLoader = null;
      await directory.retry();
      expect(directory.error, isNull);
      expect(directory.villages, contains(pipiliVillage));
    },
  );

  test('optional locations start empty and clearing parents clears dependent selections', () async {
    await directory.load(selectDefaultState: false);
    expect(directory.state, isNull);
    await directory.selectState('odisha');
    expect(directory.district, isNull);
    directory.selectDistrict('Puri');
    directory.selectVillage(pipiliVillage.id);
    expect(directory.village, pipiliVillage);
    directory.selectVillage(raghurajpurVillage.id);
    expect(directory.selectedVillages, [raghurajpurVillage]);
    directory.selectVillage('');
    expect(directory.village, isNull);
    directory.selectVillage(pipiliVillage.id);
    directory.selectDistrict('');
    expect(directory.village, isNull);
    expect(directory.district, isNull);
    directory.selectDistrict('Puri');
    directory.selectVillage(pipiliVillage.id);
    await directory.selectState('');
    expect(directory.state, isNull);
    expect(directory.district, isNull);
    expect(directory.villages, isEmpty);
    await directory.refresh();
    expect(directory.state, isNull);
  });

  test(
    'district-only drafts restore and retain active districts without villages',
    () async {
      repository.villages = [];
      repository.districtsLoader = (_) async => [
        const TourismDistrict(id: '42', name: 'Koraput'),
      ];
      await directory.load(
        stateId: 'odisha',
        districtId: '42',
        selectDefaultState: false,
      );
      expect(directory.districtRecord?.name, 'Koraput');
      expect(directory.village, isNull);
      await directory.refresh();
      expect(directory.district, '42');
      expect(directory.villages, isEmpty);
    },
  );

  test('changing states clears incompatible village selections', () async {
    await directory.load(stateId: 'odisha');
    directory.setVillageSelected(pipiliVillage.id, true);
    await directory.selectState('jharkhand');
    expect(directory.selectedVillages, isEmpty);
    expect(directory.availableVillages, isNot(contains(pipiliVillage)));
    directory.setVillageSelected(amadubiVillage.id, true);
    await directory.refresh();
    expect(directory.selectedVillages, [amadubiVillage]);
    repository.villages = [];
    await directory.refresh();
    expect(directory.selectedVillages, isEmpty);
  });

  test('district changes clear selections and rejected drafts restore their district', () async {
    const first = Village(
      id: '41',
      name: 'Adhapara',
      state: odishaState,
      district: 'Jharsuguda',
      stateId: 1,
      districtId: 2,
      image: '',
      description: '',
    );
    const other = Village(
      id: '42',
      name: 'Hadubangi',
      state: odishaState,
      district: 'Gajapati',
      stateId: 1,
      districtId: 3,
      image: '',
      description: '',
    );
    repository.villages = [first, other];
    await directory.load(
      stateId: 'odisha',
      villageId: other.id,
      selectedVillages: [other],
    );
    expect(directory.district, '3');
    expect(directory.villages, [other]);
    expect(directory.selectedVillages, [other]);
    directory.selectDistrict('2');
    expect(directory.villages, [first]);
    expect(directory.selectedVillages, isEmpty);
    directory.setVillageSelected(other.id, true);
    expect(directory.selectedVillages, isEmpty);
    directory.setVillageSelected(first.id, true);
    await directory.refresh();
    expect(directory.district, '2');
    expect(directory.selectedVillages, [first]);
  });

  test(
    'restores an available village and clears it when the state changes',
    () async {
      await directory.load(stateId: 'odisha', villageId: pipiliVillage.id);
      expect(directory.village, pipiliVillage);
      await directory.selectState('jharkhand');
      expect(directory.state, jharkhandState);
      expect(directory.village, isNull);
      expect(
        directory.villages.every((v) => v.state.id == 'jharkhand'),
        isTrue,
      );
      directory.selectVillage(pipiliVillage.id);
      expect(directory.village, isNull);
    },
  );

  test('late responses cannot overwrite a newer state selection', () async {
    await directory.load();
    final odisha = Completer<List<Village>>();
    final jharkhand = Completer<List<Village>>();
    repository.villagesLoader = (state) =>
        state.id == 'odisha' ? odisha.future : jharkhand.future;
    final older = directory.selectState('odisha');
    final newer = directory.selectState('jharkhand');
    jharkhand.complete([amadubiVillage]);
    await newer;
    odisha.complete([pipiliVillage]);
    await older;
    expect(directory.state, jharkhandState);
    expect(directory.villages, [amadubiVillage]);
    expect(directory.isLoading, isFalse);
  });

  test(
    'failed requests clear stale village choices and can be retried',
    () async {
      await directory.load(villageId: pipiliVillage.id);
      repository.villagesLoader = (_) => Future.error(StateError('Offline'));
      await directory.selectState('jharkhand');
      expect(directory.village, isNull);
      expect(directory.villages, isEmpty);
      expect(directory.canSelectVillage, isFalse);
      expect(directory.error, isNotNull);
      repository.villagesLoader = null;
      await directory.retry();
      expect(directory.error, isNull);
      expect(directory.villages, contains(amadubiVillage));
    },
  );

  test(
    'refresh removes inactive selections and handles an empty directory',
    () async {
      await directory.load(stateId: 'odisha', villageId: pipiliVillage.id);
      repository.villages = [raghurajpurVillage];
      await directory.refresh();
      expect(directory.village, isNull);
      expect(directory.villages, [raghurajpurVillage]);
      repository.states = [];
      await directory.refresh();
      expect(directory.states, isEmpty);
      expect(directory.state, isNull);
      expect(directory.canSelectVillage, isFalse);
      expect(directory.error, isNull);
    },
  );

  test(
    'registration accepts a loaded database village without demo membership',
    () async {
      const village = Village(
        id: '41',
        name: 'Adhapara',
        district: 'Jharsuguda',
        state: odishaState,
        image: '',
        description: '',
      );
      repository.villages = [village];
      await directory.load();
      final session = testVillagerProvider(
        availableVillages: () => directory.villages,
      );
      addTearDown(session.dispose);
      await session.requestCode('9876543210');
      await session.verifyCode('123456');
      expect(
        await session.submitRegistration(
          const VillagerRegistration(
            firstName: 'Sita',
            address: 'Village lane beside the school',
            phone: '9876543210',
            village: village,
            villagerType: 'Others',
            otherType: 'Local artisan',
          ),
        ),
        isNull,
      );
      expect(session.application!.registration.village!.id, '41');
    },
  );

  test('completion after disposal does not notify listeners', () async {
    final pending = Completer<List<Village>>();
    await directory.load();
    repository.villagesLoader = (_) => pending.future;
    final disposable = VillageDirectoryProvider(repository);
    final loading = disposable.load();
    await Future<void>.delayed(Duration.zero);
    disposable.dispose();
    pending.complete([pipiliVillage]);
    await loading;
  });
}

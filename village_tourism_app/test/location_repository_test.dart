import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:setu/data/demo_locations.dart';
import 'package:setu/data/location_repository.dart';
import 'package:setu/providers/village_directory_provider.dart';
import 'package:setu/service/api_client.dart';

import 'helpers/fake_api_adapter.dart';

void main() {
  late LocationRepository repository;
  late Dio client;
  setUp(() {
    client = createApiClient(baseUrl: 'https://example.test/api/v1');
    repository = LocationRepository(client: client);
  });
  tearDown(() => repository.close());

  void respondWith(Object body, {int status = 200}) {
    client.httpClientAdapter = FakeApiAdapter(
      (_) async => ResponseBody.fromString(
        jsonEncode(body),
        status,
        headers: {
          Headers.contentTypeHeader: ['application/json'],
        },
      ),
    );
  }

  Map<String, dynamic> locationPage(int page, {String district = 'Angul'}) => {
    'data': {
      'districts': [
        {'id': 2, 'name': district, 'state_id': 1},
      ],
      'villages': [
        {
          'id': page,
          'name': 'Village $page',
          'state': 'Odisha',
          'district': district,
          'state_id': 1,
          'district_id': 2,
        },
      ],
    },
    'meta': {'last_page': 2},
  };

  test(
    'village availability is parsed without removing registration choices',
    () async {
      final page = locationPage(1);
      final village =
          (page['data'] as Map<String, dynamic>)['villages'][0]
              as Map<String, dynamic>;
      page['data'] = {
        ...page['data'] as Map<String, dynamic>,
        'villages': [
          {...village, 'id': 1, 'has_listings': true},
          {...village, 'id': 2, 'has_listings': false},
          {...village, 'id': 3},
        ],
      };
      page['meta'] = {'last_page': 1};
      respondWith(page);

      final villages = await repository.fetchVillages(odishaState);

      expect(villages.map((village) => village.id), ['1', '2', '3']);
      expect(villages.map((village) => village.hasListings), [
        true,
        false,
        true,
      ]);
    },
  );

  test('directory restoration shares the first state page and keeps the saved village', () async {
    final requests = <Map<String, dynamic>>[];
    client.httpClientAdapter = FakeApiAdapter((request) async {
      requests.add(Map.of(request.queryParameters));
      final page = request.queryParameters['state'] == null
          ? {
              'data': {
                'states': [
                  {'id': 'odisha', 'name': 'Odisha', 'state_id': 1},
                ],
                'districts': [],
                'villages': [],
              },
              'meta': {'last_page': 1},
            }
          : locationPage(request.queryParameters['page'] as int? ?? 1);
      return ResponseBody.fromString(
        jsonEncode(page),
        200,
        headers: {
          Headers.contentTypeHeader: ['application/json'],
        },
      );
    });
    final directory = VillageDirectoryProvider(
      repository,
      requireDistrict: false,
    );
    addTearDown(directory.dispose);
    await directory.load(
      stateId: 'odisha',
      districtId: '2',
      villageId: '2',
      selectDefaultState: false,
    );
    expect(directory.state?.id, 'odisha');
    expect(directory.district, '2');
    expect(directory.village?.id, '2');
    expect(directory.villages, hasLength(2));
    expect(directory.error, isNull);
    expect(requests, [
      {},
      {'state': 'Odisha', 'page': 1},
      {'state': 'Odisha', 'page': 2},
    ]);
  });

  test(
    'concurrent districts and villages share page one and retain pagination',
    () async {
      final firstPage = Completer<void>();
      final firstPageStarted = Completer<void>();
      final pages = <int>[];
      client.httpClientAdapter = FakeApiAdapter((request) async {
        final page = request.queryParameters['page'] as int? ?? 1;
        pages.add(page);
        if (page == 1) {
          if (!firstPageStarted.isCompleted) firstPageStarted.complete();
          await firstPage.future;
        }
        return ResponseBody.fromString(
          jsonEncode(locationPage(page)),
          200,
          headers: {
            Headers.contentTypeHeader: ['application/json'],
          },
        );
      });
      final districts = repository.fetchDistricts(odishaState);
      final villages = repository.fetchVillages(odishaState);
      await firstPageStarted.future;
      firstPage.complete();
      expect((await districts).single.name, 'Angul');
      expect((await villages).map((village) => village.id), ['1', '2']);
      expect(pages, [1, 2]);
    },
  );

  test(
    'completed requests are refreshed rather than cached between loads',
    () async {
      var district = 'Angul';
      var calls = 0;
      client.httpClientAdapter = FakeApiAdapter((request) async {
        calls++;
        final page = locationPage(1, district: district);
        page['meta'] = {'last_page': 1};
        return ResponseBody.fromString(
          jsonEncode(page),
          200,
          headers: {
            Headers.contentTypeHeader: ['application/json'],
          },
        );
      });
      await Future.wait([
        repository.fetchDistricts(odishaState),
        repository.fetchVillages(odishaState),
      ]);
      expect(calls, 1);
      district = 'Updated district';
      final refreshed = await repository.fetchDistricts(odishaState);
      expect(calls, 2);
      expect(refreshed.single.name, 'Updated district');
    },
  );

  test(
    'failed shared requests propagate to both callers and can be retried',
    () async {
      var fail = true;
      var calls = 0;
      client.httpClientAdapter = FakeApiAdapter((request) async {
        calls++;
        return ResponseBody.fromString(
          jsonEncode(fail ? {'message': 'Offline'} : locationPage(1)),
          fail ? 503 : 200,
          headers: {
            Headers.contentTypeHeader: ['application/json'],
          },
        );
      });
      await expectLater(
        Future.wait([
          repository.fetchDistricts(odishaState),
          repository.fetchVillages(odishaState),
        ]),
        throwsA(isA<DioException>()),
      );
      expect(calls, 1);
      fail = false;
      expect(
        (await repository.fetchDistricts(odishaState)).single.name,
        'Angul',
      );
      expect(calls, 2);
    },
  );

  test(
    'concurrent requests for different states do not share responses',
    () async {
      final states = <String>[];
      client.httpClientAdapter = FakeApiAdapter((request) async {
        final state = request.queryParameters['state'] as String;
        states.add(state);
        return ResponseBody.fromString(
          jsonEncode({
            'data': {
              'districts': [
                {'id': state == 'Odisha' ? 1 : 2, 'name': '$state district'},
              ],
            },
          }),
          200,
          headers: {
            Headers.contentTypeHeader: ['application/json'],
          },
        );
      });
      final results = await Future.wait([
        repository.fetchDistricts(odishaState),
        repository.fetchDistricts(jharkhandState),
      ]);
      expect(states, ['Odisha', 'Jharkhand']);
      expect(results[0].single.name, 'Odisha district');
      expect(results[1].single.name, 'Jharkhand district');
    },
  );

  test(
    'loads server states and requests JSON from the configured API',
    () async {
      client.httpClientAdapter = FakeApiAdapter((request) async {
        expect(
          request.uri.toString(),
          'https://example.test/api/v1/registration-locations',
        );
        expect(request.headers['Accept'], 'application/json');
        return ResponseBody.fromString(
          jsonEncode({
            'data': {
              'states': [
                {'id': 'odisha', 'name': 'Odisha'},
              ],
            },
          }),
          200,
          headers: {
            Headers.contentTypeHeader: ['application/json'],
          },
        );
      });
      final states = await repository.fetchStates();
      expect(states.single.id, 'odisha');
      expect(states.single.label, 'Odisha');
    },
  );

  test(
    'loads district masters independently of villages and retains state IDs',
    () async {
      respondWith({
        'data': {
          'states': [
            {'id': 'odisha', 'name': 'Odisha', 'state_id': 21},
          ],
          'districts': [
            {'id': 42, 'name': 'Koraput', 'state_id': 21},
          ],
          'villages': [],
        },
        'meta': {'last_page': 1},
      });
      final state = (await repository.fetchStates()).single;
      expect(state.databaseId, 21);
      final districts = await repository.fetchDistricts(state);
      expect(districts.single.id, '42');
      expect(districts.single.name, 'Koraput');
      expect(await repository.fetchVillages(state), isEmpty);
      respondWith({
        'data': {
          'districts': [
            {'id': 'wrong', 'name': 'Koraput'},
          ],
        },
      });
      await expectLater(
        repository.fetchDistricts(state),
        throwsFormatException,
      );
    },
  );

  test(
    'loads all village pages with a state filter and keeps database IDs',
    () async {
      final pages = <int>[];
      client.httpClientAdapter = FakeApiAdapter((request) async {
        expect(request.uri.path, '/api/v1/registration-locations');
        expect(request.queryParameters['state'], 'Odisha');
        final page = request.queryParameters['page'] as int;
        pages.add(page);
        return ResponseBody.fromString(
          jsonEncode({
            'data': {
              'villages': [
                {
                  'id': page,
                  'name': 'Village $page',
                  'district': 'Angul',
                  'state_id': 1,
                  'district_id': 2,
                  'state': 'Odisha',
                },
              ],
            },
            'meta': {'last_page': 2},
          }),
          200,
          headers: {
            Headers.contentTypeHeader: ['application/json'],
          },
        );
      });
      final villages = await repository.fetchVillages(odishaState);
      expect(pages, [1, 2]);
      expect(villages.map((item) => item.id), ['1', '2']);
      expect(villages.first.district, 'Angul');
      expect(villages.first.stateId, 1);
      expect(villages.first.districtId, 2);
    },
  );

  test('does not accept a village belonging to another state', () async {
    respondWith({
      'data': {
        'villages': [
          {
            'id': 1,
            'name': 'Village',
            'district': 'Dumka',
            'state': 'Jharkhand',
          },
        ],
      },
      'meta': {'last_page': 1},
    });
    await expectLater(
      repository.fetchVillages(odishaState),
      throwsFormatException,
    );
  });

  test(
    'rejects malformed location payloads instead of showing demo options',
    () async {
      respondWith({
        'data': [
          {'name': 'Odisha'},
        ],
      });
      await expectLater(repository.fetchStates(), throwsFormatException);
      respondWith({
        'data': {'villages': []},
        'meta': {'last_page': 0},
      });
      await expectLater(
        repository.fetchVillages(odishaState),
        throwsFormatException,
      );
    },
  );

  test('rejects registration villages missing master IDs', () async {
    respondWith({
      'data': {
        'villages': [
          {'id': 1, 'name': 'Village', 'district': 'Angul', 'state': 'Odisha'},
        ],
      },
      'meta': {'last_page': 1},
    });
    await expectLater(
      repository.fetchVillages(odishaState),
      throwsFormatException,
    );
  });

  test('propagates server errors for the retry state', () async {
    respondWith({'message': 'Service unavailable'}, status: 503);
    await expectLater(repository.fetchStates(), throwsA(isA<DioException>()));
  });
}

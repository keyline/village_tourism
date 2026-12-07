import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:setu/data/demo_locations.dart';
import 'package:setu/data/location_repository.dart';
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

import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:setu/data/push_device_repository.dart';

import 'helpers/fake_api_adapter.dart';

void main() {
  test(
    'register and remove authenticate the active role and validate the binding',
    () async {
      final requests = <RequestOptions>[];
      Object body = {
        'data': {
          'registered': true,
          'binding_id': '00000000-0000-4000-8000-000000000099',
        },
      };
      final dio = Dio(BaseOptions(baseUrl: 'https://api.example/api/v1/'));
      dio.httpClientAdapter = FakeApiAdapter((request) async {
        requests.add(request);
        return ResponseBody.fromString(
          jsonEncode(body),
          200,
          headers: {
            Headers.contentTypeHeader: [Headers.jsonContentType],
          },
        );
      });
      final repository = PushDeviceRepository(client: dio);
      addTearDown(repository.close);
      for (final host in [false, true]) {
        expect(
          await repository.register(
            'test-session',
            host: host,
            installationKey: 'private-installation',
            fid: 'abcdefghijklmnopqrstuv',
            platform: host ? 'ios' : 'android',
          ),
          '00000000-0000-4000-8000-000000000099',
        );
        final request = requests.last;
        expect(request.path, '${host ? 'villager' : 'tourist'}/push-device');
        expect(request.headers['Authorization'], 'Bearer test-session');
        expect(
          (request.data as Map).keys,
          unorderedEquals(['installation_key', 'fid', 'platform']),
        );
        await repository.remove(
          'test-session',
          host: host,
          installationKey: 'private-installation',
        );
        expect(requests.last.method, 'DELETE');
        expect(requests.last.data, {
          'installation_key': 'private-installation',
        });
      }
      body = {
        'data': {'registered': false},
      };
      expect(
        await repository.register(
          'session',
          host: true,
          installationKey: 'key',
          fid: 'fid',
          platform: 'ios',
        ),
        isNull,
      );
      body = {
        'data': {'registered': true, 'binding_id': '../admin'},
      };
      await expectLater(
        repository.register(
          'session',
          host: true,
          installationKey: 'key',
          fid: 'fid',
          platform: 'ios',
        ),
        throwsFormatException,
      );
    },
  );
}

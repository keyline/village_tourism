import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:setu/data/villager_repository.dart';
import 'package:setu/models/villager_registration.dart';
import 'package:setu/service/api_client.dart';

import 'helpers/fake_api_adapter.dart';

void main() {
  late Dio client;
  late VillagerRepository repository;
  setUp(() {
    client = createApiClient(baseUrl: 'https://example.test/api/v1/');
    repository = VillagerRepository(client: client);
  });
  tearDown(() => repository.close());

  final application = {
    'id': 1,
    'name': 'Sita',
    'phone': '9876543210',
    'address': 'Near the village school',
    'status': 'pending',
    'submission_version': 1,
    'submitted_at': '2026-12-03T10:00:00Z',
    'rejection_reason': null,
    'village': {
      'id': 41,
      'name': 'Adhapara',
      'district': 'Jharsuguda',
      'state': 'Odisha',
      'state_id': 1,
      'district_id': 2,
    },
  };
  ResponseBody response(Object body, [int status = 200]) =>
      ResponseBody.fromString(
        jsonEncode(body),
        status,
        headers: {
          Headers.contentTypeHeader: ['application/json'],
        },
      );

  test('OTP, authenticated application and logout use the common client and correct identity', () async {
    final calls = <String>[];
    client.httpClientAdapter = FakeApiAdapter((request) async {
      calls.add('${request.method} ${request.uri.path}');
      expect(request.headers['Accept'], 'application/json');
      switch (request.uri.path) {
        case '/api/v1/villager/otp':
          expect(request.data, {'phone': '9876543210'});
          expect(request.headers['Authorization'], isNull);
          return response({
            'data': {
              'challenge_id': 'challenge',
              'expires_in': 300,
              'resend_after': 60,
              'local_code': '123456',
            },
          });
        case '/api/v1/villager/otp/verify':
          expect(request.data, {'challenge_id': 'challenge', 'code': '123456'});
          return response({
            'data': {
              'token': 'token',
              'phone': '9876543210',
              'application': application,
            },
          });
        case '/api/v1/villager/application':
          expect(request.headers['Authorization'], 'Bearer token');
          expect(request.data, {
            'first_name': 'Sita',
            'last_name': '',
            'state_id': 1,
            'district_id': 2,
            'village_id': 41,
            'email': null,
            'submission_version': 1,
          });
          return response({
            'data': {...application, 'submission_version': 2},
          });
        case '/api/v1/villager/me':
          expect(request.headers['Authorization'], 'Bearer token');
          return response({
            'data': {'phone': '9876543210', 'application': application},
          });
        case '/api/v1/villager/session':
          expect(request.headers['Authorization'], 'Bearer token');
          return response({'message': 'Signed out.'});
        default:
          fail('Unexpected API request');
      }
    });
    final challenge = await repository.requestCode('9876543210');
    expect(challenge.resendAfter, const Duration(seconds: 60));
    final result = await repository.verifyCode(challenge.id, '123456');
    final details = result.session.application!.registration;
    expect(details.village!.id, '41');
    expect(details.village!.state.id, 'odisha');
    final submitted = await repository.submitRegistration(
      result.token,
      VillagerRegistration(
        firstName: ' Sita ',
        address: ' Near the village school ',
        phone: details.phone,
        village: details.village,
        villagerType: 'Others',
        otherType: 'Local artisan',
      ),
      1,
    );
    expect(submitted.submissionVersion, 2);
    expect(
      (await repository.fetchSession(result.token))
          .application!
          .registration
          .name,
      'Sita',
    );
    await repository.signOut(result.token);
    expect(calls, [
      'POST /api/v1/villager/otp',
      'POST /api/v1/villager/otp/verify',
      'POST /api/v1/villager/application',
      'GET /api/v1/villager/me',
      'DELETE /api/v1/villager/session',
    ]);
  });

  test(
    'optional email and partial location round-trip and can be cleared',
    () async {
      final optional = {
        ...application,
        'email': 'sita@example.test',
        'state': {'id': 'odisha', 'name': 'Odisha', 'state_id': 21},
        'district': {'id': 42, 'name': 'Koraput', 'state_id': 21},
        'village': null,
        'villages': [],
        'address': null,
      };
      var writes = 0;
      client.httpClientAdapter = FakeApiAdapter((request) async {
        expect(request.headers['Authorization'], 'Bearer token');
        if (request.method == 'POST') {
          writes++;
          expect(request.data, {
            'first_name': 'Sita',
            'last_name': '',
            'email': writes == 1 ? 'sita@example.test' : null,
            'state_id': writes == 1 ? 21 : null,
            'district_id': writes == 1 ? 42 : null,
            'village_id': null,
            'submission_version': 1,
          });
          return response({
            'data': writes == 1
                ? optional
                : {...optional, 'email': null, 'state': null, 'district': null},
          });
        }
        return response({
          'data': {'phone': '9876543210', 'application': optional},
        });
      });
      final restored = (await repository.fetchSession('token'))
          .application!
          .registration;
      expect(restored.email, 'sita@example.test');
      expect(restored.village, isNull);
      expect(restored.stateId, 21);
      expect(restored.districtId, 42);
      expect(restored.locationLabel, 'Koraput, Odisha');
      final saved = await repository.submitRegistration('token', restored, 1);
      expect(saved.registration.stateId, 21);
      final cleared = await repository.submitRegistration(
        'token',
        const VillagerRegistration(firstName: 'Sita', phone: '9876543210'),
        1,
      );
      expect(cleared.registration.villages, isEmpty);
      expect(cleared.registration.locationLabel, 'Location not added');
      expect(cleared.registration.email, isEmpty);
    },
  );

  test('an expired session is propagated for the provider to clear', () async {
    client.httpClientAdapter = FakeApiAdapter(
      (_) async => response({'message': 'Please sign in again.'}, 401),
    );
    await expectLater(
      repository.fetchSession('expired'),
      throwsA(
        isA<DioException>().having(
          (e) => e.response?.statusCode,
          'status',
          401,
        ),
      ),
    );
  });

  test(
    'older profiles still load and submit the current single-location fields',
    () async {
      final second = {
        'id': 73,
        'name': 'Hadubangi',
        'district': 'Jharsuguda',
        'state': 'Odisha',
        'state_id': 1,
        'district_id': 2,
      };
      final updated = {
        ...application,
        'name': 'Sita Das',
        'address': null,
        'villager_type': 'Guide Tour Agency',
        'guide_type': 'Paraja',
        'other_type': null,
        'villages': [application['village'], second],
      };
      client.httpClientAdapter = FakeApiAdapter((request) async {
        expect(request.headers['Authorization'], 'Bearer token');
        if (request.uri.path.endsWith('/registration-options')) {
          return response({
            'data': {
              'villager_types': [
                {'value': 'Guide Tour Agency', 'detail_field': 'guide_type'},
              ],
              'guide_types': ['Paraja'],
            },
          });
        }
        if (request.method == 'POST') {
          expect(request.data, {
            'first_name': 'Sita',
            'last_name': 'Das',
            'state_id': 1,
            'district_id': 2,
            'village_id': 41,
            'email': null,
            'submission_version': 1,
          });
          return response({'data': updated});
        }
        return response({
          'data': {'phone': '9876543210', 'application': updated},
        });
      });
      final options = await repository.fetchRegistrationOptions('token');
      expect(options.types.single.detailField, 'guide_type');
      expect(options.guideTypes, ['Paraja']);
      final details = (await repository.fetchSession('token'))
          .application!
          .registration;
      expect(details.firstName, 'Sita');
      expect(details.lastName, 'Das');
      expect(details.villages.map((village) => village.state.id), [
        'odisha',
        'odisha',
      ]);
      final submitted = await repository.submitRegistration(
        'token',
        details,
        1,
      );
      expect(submitted.registration.villages, hasLength(2));
      expect(submitted.registration.guideType, 'Paraja');
    },
  );

  test('admin-created profiles without an address can sign in and restore their session', () async {
    client.httpClientAdapter = FakeApiAdapter(
      (request) async => response({
        'data': {
          if (request.uri.path.endsWith('/verify'))
            'token': 'admin-created-token',
          'phone': '9876543210',
          'application': {
            ...application,
            'address': null,
            'status': 'approved',
          },
        },
      }),
    );
    final verified = await repository.verifyCode('challenge', '123456');
    expect(verified.session.application!.registration.address, isEmpty);
    final restored = await repository.fetchSession(verified.token);
    expect(restored.application!.registration.name, 'Sita');
    expect(restored.application!.registration.address, isEmpty);
    expect(restored.application!.status.name, 'approved');
  });
}

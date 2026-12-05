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
            'name': 'Sita',
            'address': 'Near the village school',
            'village_id': 41,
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
    expect(details.village.id, '41');
    expect(details.village.state.id, 'odisha');
    final submitted = await repository.submitRegistration(
      result.token,
      VillagerRegistration(
        name: ' Sita ',
        address: ' Near the village school ',
        phone: details.phone,
        village: details.village,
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

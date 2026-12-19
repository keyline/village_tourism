import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:setu/providers/connection_provider.dart';
import 'package:setu/service/connection_interceptor.dart';

import 'helpers/fake_api_adapter.dart';

void main() {
  late ConnectionProvider connection;
  late Dio client;
  late bool reachable;
  late int requests;
  late Completer<void> blocked;

  setUp(() {
    reachable = false;
    requests = 0;
    blocked = Completer<void>();
    connection = ConnectionProvider(
      checkNetwork: () async => true,
      networkChanges: const Stream.empty(),
      probe: () async {},
    );
    connection.addListener(() {
      if (connection.isBlocked && !blocked.isCompleted) blocked.complete();
    });
    client = Dio(BaseOptions(baseUrl: 'https://setu.test/api/v1/'));
    client.interceptors.add(ConnectionInterceptor(connection, client));
    client.httpClientAdapter = FakeApiAdapter((request) async {
      requests++;
      if (!reachable) {
        throw DioException(
          requestOptions: request,
          type: DioExceptionType.connectionError,
        );
      }
      return ResponseBody.fromString(
        '{"data":[]}',
        200,
        headers: {
          Headers.contentTypeHeader: ['application/json'],
        },
      );
    });
  });
  tearDown(() {
    connection.dispose();
    client.close(force: true);
  });

  testWidgets(
    'automatic recovery releases reads without replaying a submission',
    (tester) async {
      final submission = expectLater(
        client.post('tourist/enquiries', data: {'message': 'Unsent enquiry'}),
        throwsA(isA<DioException>()),
      );
      await tester.pump(Duration.zero);
      await submission;
      expect(connection.isBlocked, isTrue);
      expect(requests, 1);
      final read = client.get(
        'tourist/listings',
        queryParameters: {'q': 'craft'},
      );
      await tester.pump(Duration.zero);
      expect(requests, 1);

      reachable = true;
      await tester.pump(const Duration(seconds: 5));
      await tester.pump(Duration.zero);
      final result = await read;
      expect(result.requestOptions.queryParameters, {'q': 'craft'});
      expect(requests, 2);
      expect(connection.isBlocked, isFalse);
      await tester.pump(const Duration(seconds: 20));
      expect(requests, 2);
    },
  );

  test('failed reads wait for verified recovery and retry once with the same query', () async {
    final response = client.get(
      'tourist/listings',
      queryParameters: {'q': 'craft'},
    );
    await blocked.future;
    expect(connection.issue, ConnectionIssue.unreachable);
    expect(requests, 1);
    reachable = true;
    await connection.retry();
    final result = await response;
    expect(result.requestOptions.queryParameters, {'q': 'craft'});
    expect(requests, 2);
    expect(connection.isBlocked, isFalse);
  });

  for (final method in ['POST', 'PUT', 'PATCH', 'DELETE']) {
    test(
      '$method failures are returned without replaying the submission',
      () async {
        await expectLater(
          client.request(
            'villager/content/tours',
            data: {'name': 'Draft'},
            options: Options(method: method),
          ),
          throwsA(isA<DioException>()),
        );
        expect(connection.isBlocked, isTrue);
        reachable = true;
        await connection.retry();
        expect(requests, 1);
      },
    );
  }

  test('writes started offline never reach the adapter', () async {
    connection.reportFailure();
    await expectLater(
      client.post('tourist/enquiries'),
      throwsA(isA<DioException>()),
    );
    expect(requests, 0);
  });

  test('server, authentication, validation, cancellation and certificate errors do not show offline', () async {
    for (final status in [401, 403, 409, 422, 429, 500, 503]) {
      client.httpClientAdapter = FakeApiAdapter(
        (_) async => ResponseBody.fromString('{}', status),
      );
      await expectLater(client.get('test'), throwsA(isA<DioException>()));
      expect(
        connection.isBlocked,
        isFalse,
        reason: 'HTTP $status is reachable',
      );
    }
    for (final type in [
      DioExceptionType.cancel,
      DioExceptionType.badCertificate,
    ]) {
      client.httpClientAdapter = FakeApiAdapter(
        (request) async =>
            throw DioException(requestOptions: request, type: type),
      );
      await expectLater(client.get('test'), throwsA(isA<DioException>()));
      expect(connection.isBlocked, isFalse);
    }
  });

  test(
    'a second transport failure is returned without an infinite retry loop',
    () async {
      final response = client.get('states');
      final result = expectLater(response, throwsA(isA<DioException>()));
      await blocked.future;
      await connection.retry();
      await result;
      expect(requests, 2);
      expect(connection.isBlocked, isTrue);
    },
  );

  test('cancelled waiting reads do not run after reconnection', () async {
    final cancel = CancelToken();
    final response = client.get('states', cancelToken: cancel);
    final result = expectLater(
      response,
      throwsA(
        isA<DioException>().having(
          (e) => e.type,
          'type',
          DioExceptionType.cancel,
        ),
      ),
    );
    await blocked.future;
    cancel.cancel();
    await result;
    reachable = true;
    await connection.retry();
    expect(requests, 1);
  });

  test('disposing the connection releases suspended reads', () async {
    final response = client.get('states');
    final result = expectLater(response, throwsA(isA<DioException>()));
    await blocked.future;
    connection.dispose();
    await result;
    connection = ConnectionProvider(
      checkNetwork: () async => true,
      networkChanges: const Stream.empty(),
      probe: () async {},
    );
  });
}

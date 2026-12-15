import 'package:dio/dio.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:setu/providers/connection_provider.dart';
import 'package:setu/service/connection_monitor.dart';

import 'helpers/fake_api_adapter.dart';

void main() {
  test(
    'platform connectivity checks detect an offline device at startup',
    () async {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
            const MethodChannel('dev.fluttercommunity.plus/connectivity'),
            (_) async => ['none'],
          );
      final connection = createConnectionProvider();
      addTearDown(connection.dispose);
      await connection.check();
      expect(connection.issue, ConnectionIssue.offline);
    },
  );

  test(
    'recovery probe uses an unauthenticated read of the configured API',
    () async {
      final client = Dio(BaseOptions(baseUrl: 'https://setu.test/api/v1/'));
      addTearDown(client.close);
      client.httpClientAdapter = FakeApiAdapter((request) async {
        expect(request.method, 'GET');
        expect(request.uri.toString(), 'https://setu.test/api/v1/states');
        expect(request.headers.containsKey('Authorization'), isFalse);
        expect(request.followRedirects, isFalse);
        expect(request.receiveTimeout, const Duration(seconds: 8));
        return ResponseBody.fromString(
          '{"data":[]}',
          200,
          headers: {
            Headers.contentTypeHeader: ['application/json'],
          },
        );
      });
      await probeApiConnection(client: client);
    },
  );

  test('captive portal redirects and HTML cannot claim API recovery', () async {
    final client = Dio(BaseOptions(baseUrl: 'https://setu.test/api/v1/'));
    addTearDown(client.close);
    for (final status in [200, 302]) {
      client.httpClientAdapter = FakeApiAdapter(
        (_) async =>
            ResponseBody.fromString('<html>Sign in to Wi-Fi</html>', status),
      );
      await expectLater(
        probeApiConnection(client: client),
        throwsA(isA<FormatException>()),
      );
    }
  });

  test(
    'HTTP server and authentication errors indicate reachability, not offline',
    () async {
      final client = Dio(BaseOptions(baseUrl: 'https://setu.test/api/v1/'));
      addTearDown(client.close);
      for (final status in [401, 403, 429, 500, 503]) {
        client.httpClientAdapter = FakeApiAdapter(
          (_) async => ResponseBody.fromString('{}', status),
        );
        await probeApiConnection(client: client);
      }
    },
  );
}

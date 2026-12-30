import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:setu/data/app_update_repository.dart';
import 'package:setu/models/app_update_policy.dart';
import 'package:setu/providers/app_update_provider.dart';

const playLink = 'https://play.google.com/store/apps/details?id=com.setu.app';
const appleLink = 'https://apps.apple.com/in/app/setu/id123456789';

AppUpdatePolicy policy(
  String minimum, [
  MobilePlatform platform = MobilePlatform.android,
]) => AppUpdatePolicy.fromJson({
  'minimum_version': minimum,
  'store_url': platform == MobilePlatform.android ? playLink : appleLink,
}, platform);

void main() {
  test(
    'versions compare numerically and require only strictly older versions',
    () {
      final required = policy('1.10.0');
      for (final older in ['0.99.99', '1.9.99', '1.0.10']) {
        expect(required.requiresUpdate(AppVersion.parse(older)), isTrue);
      }
      for (final supported in ['1.10.0', '1.10.1', '1.11.0', '2.0.0']) {
        expect(required.requiresUpdate(AppVersion.parse(supported)), isFalse);
      }
      expect(
        const AppUpdatePolicy().requiresUpdate(AppVersion.parse('0.1.0')),
        isFalse,
      );
    },
  );

  test('invalid versions cannot silently become a required update', () {
    for (final value in [
      'v1.2.3',
      '1.2',
      '1.2.3.4',
      '01.2.3',
      '1x2x3',
      '1.2.3+4',
      '-1.0.0',
      '100000.0.0',
    ]) {
      expect(() => AppVersion.parse(value), throwsFormatException);
    }
  });

  test('store links stay on the correct platform and app page', () {
    expect(policy('1.0.0').storeUrl.toString(), playLink);
    expect(policy('1.0.0', MobilePlatform.ios).storeUrl.toString(), appleLink);
    for (final platform in MobilePlatform.values) {
      for (final link in [
        'javascript:alert(1)',
        'https://example.test/app/id123',
        'https://play.google.com.evil.test/store/apps/details?id=com.example.app',
        'https://play.google.com/store/apps/details',
        'http://play.google.com/store/apps/details?id=com.example.app',
        'https://person@play.google.com/store/apps/details?id=com.example.app',
        'https://apps.apple.com/',
        'https://apps.apple.com:444/app/id123',
        'https://apps.apple.com/app/id123#link',
        platform == MobilePlatform.android ? appleLink : playLink,
      ]) {
        expect(
          () => AppUpdatePolicy.fromJson({
            'minimum_version': '1.0.0',
            'store_url': link,
          }, platform),
          throwsFormatException,
        );
      }
    }
  });

  test('missing response fields cannot clear a cached requirement', () {
    for (final data in <Map<String, dynamic>>[
      {},
      {'minimum_version': null},
      {'store_url': null},
      {'minimum_version': 3, 'store_url': playLink},
      {'minimum_version': '1.0.0', 'store_url': null},
    ]) {
      expect(
        () => AppUpdatePolicy.fromJson(data, MobilePlatform.android),
        throwsFormatException,
      );
    }
  });

  group('update state', () {
    late SharedPreferences preferences;
    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      preferences = await SharedPreferences.getInstance();
    });

    AppUpdateProvider create({
      Future<AppUpdatePolicy> Function(MobilePlatform)? load,
      String installed = '0.1.0',
      MobilePlatform? platform = MobilePlatform.android,
      DateTime Function()? now,
    }) {
      final result = AppUpdateProvider(
        platform: platform,
        preferences: preferences,
        loadVersion: () async => installed,
        loadPolicy: load ?? (_) async => policy('1.0.0'),
        now: now,
      );
      addTearDown(result.dispose);
      return result;
    }

    test(
      'unavailable installed version cannot bypass verification and can retry',
      () async {
        var fail = true;
        var versionCalls = 0;
        final update = AppUpdateProvider(
          platform: MobilePlatform.android,
          preferences: preferences,
          loadVersion: () async {
            versionCalls++;
            if (fail) {
              throw StateError('native version temporarily unavailable');
            }
            return '0.1.0';
          },
          loadPolicy: (_) async => policy('1.0.0'),
        );
        addTearDown(update.dispose);
        await update.check();
        expect(update.isReady, isFalse);
        expect(update.isBlocked, isTrue);
        expect(update.checkFailed, isTrue);
        fail = false;
        await update.check(force: true);
        expect(update.requiresUpdate, isTrue);
        await update.check(force: true);
        expect(versionCalls, 2);
      },
    );

    test(
      'policy loads alongside installed metadata without bypassing the gate',
      () async {
        final version = Completer<String>();
        final response = Completer<AppUpdatePolicy>();
        var policyStarted = false;
        final update = AppUpdateProvider(
          platform: MobilePlatform.android,
          preferences: preferences,
          loadVersion: () => version.future,
          loadPolicy: (_) {
            policyStarted = true;
            return response.future;
          },
        );
        addTearDown(update.dispose);
        final pending = update.check();
        expect(policyStarted, isTrue);
        response.complete(policy('1.0.0'));
        await Future<void>.delayed(Duration.zero);
        expect(update.isReady, isFalse);
        expect(update.isBlocked, isTrue);
        version.complete('0.1.0');
        await pending;
        expect(update.requiresUpdate, isTrue);
        expect(update.isBlocked, isTrue);
      },
    );

    test('an early policy failure is handled after restoring the cached requirement', () async {
      await preferences.setString(
        'setu.app_update.android',
        jsonEncode(policy('1.0.0').toJson()),
      );
      final version = Completer<String>();
      final update = AppUpdateProvider(
        platform: MobilePlatform.android,
        preferences: preferences,
        loadVersion: () => version.future,
        loadPolicy: (_) async => throw StateError('Offline'),
      );
      addTearDown(update.dispose);
      final pending = update.check();
      await Future<void>.delayed(Duration.zero);
      expect(update.isBlocked, isTrue);
      version.complete('0.1.0');
      await pending;
      expect(update.checkFailed, isTrue);
      expect(update.requiresUpdate, isTrue);
      expect(update.isBlocked, isTrue);
    });

    test(
      'a cached required update appears while the policy request is pending',
      () async {
        await preferences.setString(
          'setu.app_update.android',
          jsonEncode(policy('1.0.0').toJson()),
        );
        final response = Completer<AppUpdatePolicy>();
        final update = create(load: (_) => response.future);
        final pending = update.check();
        await Future<void>.delayed(Duration.zero);
        expect(update.isReady, isTrue);
        expect(update.requiresUpdate, isTrue);
        expect(update.isChecking, isTrue);
        response.complete(const AppUpdatePolicy());
        await pending;
        expect(update.isBlocked, isFalse);
      },
    );

    test('startup stays covered until the first check finishes', () async {
      final response = Completer<AppUpdatePolicy>();
      final update = create(load: (_) => response.future);
      final pending = update.check();
      await Future<void>.delayed(Duration.zero);
      expect(update.isReady, isFalse);
      expect(update.isBlocked, isTrue);
      response.complete(policy('1.0.0'));
      await pending;
      expect(update.requiresUpdate, isTrue);
      expect(update.isBlocked, isTrue);
      expect(update.isChecking, isFalse);
    });

    test('equal and newer installed versions are allowed', () async {
      for (final installed in ['1.0.0', '1.0.1', '2.0.0']) {
        final update = create(installed: installed);
        await update.check();
        expect(update.isBlocked, isFalse);
      }
    });

    test(
      'a confirmed requirement survives app restart and network failure',
      () async {
        final first = create();
        await first.check();
        final restarted = create(
          load: (_) async => throw StateError('offline'),
        );
        await restarted.check();
        expect(restarted.isReady, isTrue);
        expect(restarted.requiresUpdate, isTrue);
        expect(restarted.policy!.storeUrl.toString(), playLink);
        expect(restarted.checkFailed, isTrue);
      },
    );

    test(
      'failed checks cannot introduce a new lockout or clear an old one',
      () async {
        var fail = false;
        final update = create(
          load: (_) async {
            if (fail) throw const FormatException('bad response');
            return policy('1.0.0');
          },
        );
        await update.check();
        fail = true;
        await update.check(force: true);
        expect(update.requiresUpdate, isTrue);
        final fresh = create(
          platform: MobilePlatform.ios,
          load: (_) async => throw StateError('offline'),
        );
        await fresh.check();
        expect(fresh.isBlocked, isFalse);
        expect(fresh.checkFailed, isTrue);
      },
    );

    test(
      'clearing the minimum on admin also clears the persisted requirement',
      () async {
        var value = policy('1.0.0');
        final update = create(load: (_) async => value);
        await update.check();
        expect(update.requiresUpdate, isTrue);
        value = const AppUpdatePolicy();
        await update.check(force: true);
        expect(update.isBlocked, isFalse);
        final restarted = create(
          load: (_) async => throw StateError('offline'),
        );
        await restarted.check();
        expect(restarted.requiresUpdate, isFalse);
      },
    );

    test('Android cached policy cannot affect iOS', () async {
      await create().check();
      final ios = create(
        platform: MobilePlatform.ios,
        load: (platform) async {
          expect(platform, MobilePlatform.ios);
          return const AppUpdatePolicy();
        },
      );
      await ios.check();
      expect(ios.isBlocked, isFalse);
    });

    test(
      'concurrent checks share a request and foreground checks are throttled',
      () async {
        var time = DateTime(2026, 12, 15);
        var calls = 0;
        final response = Completer<AppUpdatePolicy>();
        final update = create(
          now: () => time,
          load: (_) {
            calls++;
            return response.future;
          },
        );
        final first = update.check();
        final second = update.check(force: true);
        expect(identical(first, second), isTrue);
        response.complete(const AppUpdatePolicy());
        await first;
        await update.check();
        expect(calls, 1);
        time = time.add(const Duration(minutes: 5));
        await update.check();
        expect(calls, 2);
        await update.check(force: true);
        expect(calls, 3);
      },
    );

    test(
      'unsupported platforms do not fetch policy or installed version',
      () async {
        final update = create(
          platform: null,
          load: (_) => throw StateError('must not call'),
        );
        await update.check();
        expect(update.isReady, isTrue);
        expect(update.isBlocked, isFalse);
      },
    );

    test(
      'malformed cached settings do not prevent fresh policy checks',
      () async {
        await preferences.setString('setu.app_update.android', 'bad json');
        final update = create();
        await update.check();
        expect(update.requiresUpdate, isTrue);
      },
    );

    test('late responses after disposal cannot notify a removed app', () async {
      final response = Completer<AppUpdatePolicy>();
      final update = AppUpdateProvider(
        platform: MobilePlatform.android,
        preferences: preferences,
        loadVersion: () async => '0.1.0',
        loadPolicy: (_) => response.future,
      );
      final pending = update.check();
      await Future<void>.delayed(Duration.zero);
      update.dispose();
      response.complete(policy('1.0.0'));
      await pending;
    });
  });

  test(
    'repository reads only the requested platform from the public endpoint',
    () async {
      final client = Dio(BaseOptions(baseUrl: 'https://example.test/api/v1/'));
      client.interceptors.add(
        InterceptorsWrapper(
          onRequest: (request, handler) {
            expect(request.path, 'app-settings/app-updates');
            expect(request.method, 'GET');
            expect(
              request.headers.keys.any(
                (key) => key.toLowerCase() == 'authorization',
              ),
              isFalse,
            );
            handler.resolve(
              Response(
                requestOptions: request,
                data: {
                  'data': {
                    'android': policy('1.10.0').toJson(),
                    'ios': policy('2.0.0', MobilePlatform.ios).toJson(),
                  },
                },
              ),
            );
          },
        ),
      );
      final repository = AppUpdateRepository(client: client);
      addTearDown(repository.close);
      expect(
        (await repository.fetchPolicy(MobilePlatform.android))
            .minimumVersion!
            .label,
        '1.10.0',
      );
      expect(
        (await repository.fetchPolicy(MobilePlatform.ios)).storeUrl.toString(),
        appleLink,
      );
    },
  );

  test(
    'repository rejects unexpected response shapes and invalid links',
    () async {
      final client = Dio();
      var body = <String, dynamic>{};
      client.interceptors.add(
        InterceptorsWrapper(
          onRequest: (request, handler) {
            handler.resolve(Response(requestOptions: request, data: body));
          },
        ),
      );
      final repository = AppUpdateRepository(client: client);
      addTearDown(repository.close);
      for (final data in [
        <String, dynamic>{},
        {'data': <dynamic>[]},
        {
          'data': {'android': <String, dynamic>{}},
        },
        {
          'data': {
            'android': {'minimum_version': '1.0.0', 'store_url': appleLink},
          },
        },
      ]) {
        body = jsonDecode(jsonEncode(data)) as Map<String, dynamic>;
        await expectLater(
          repository.fetchPolicy(MobilePlatform.android),
          throwsFormatException,
        );
      }
    },
  );
}

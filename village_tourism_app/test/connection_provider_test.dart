import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:setu/providers/connection_provider.dart';

void main() {
  late StreamController<bool> changes;
  late ConnectionProvider connection;
  late bool available;
  late int probes;
  late Future<void> Function() probe;

  setUp(() {
    changes = StreamController<bool>.broadcast();
    available = true;
    probes = 0;
    probe = () async {};
    connection = ConnectionProvider(
      checkNetwork: () async => available,
      networkChanges: changes.stream,
      probe: () async {
        probes++;
        await probe();
      },
    );
  });
  tearDown(() async {
    connection.dispose();
    await changes.close();
  });

  testWidgets('failed probes repeat and recover without a network event', (
    tester,
  ) async {
    probe = () async => throw StateError('Unavailable server');
    connection.reportFailure();
    final waiting = connection.whenConnected;
    await tester.pump(const Duration(seconds: 5));
    expect(probes, 1);
    expect(connection.issue, ConnectionIssue.unreachable);
    expect(connection.retryFailed, isTrue);

    probe = () async {};
    await tester.pump(const Duration(seconds: 5));
    expect(await waiting, isTrue);
    expect(probes, 2);
    expect(connection.isBlocked, isFalse);
    expect(connection.retryFailed, isFalse);

    await tester.pump(const Duration(seconds: 20));
    expect(probes, 2);
  });

  testWidgets('manual retry replaces the scheduled check without overlap', (
    tester,
  ) async {
    connection.reportFailure();
    await tester.pump(const Duration(seconds: 4));
    final response = Completer<void>();
    probe = () => response.future;
    final manualRetry = connection.retry();
    await tester.pump();
    await tester.pump(const Duration(seconds: 20));
    expect(probes, 1);
    expect(connection.isChecking, isTrue);
    expect(connection.retry(), same(manualRetry));

    response.completeError(StateError('Unavailable server'));
    await tester.pump();
    await manualRetry;
    expect(connection.isBlocked, isTrue);
    probe = () async {};
    await tester.pump(const Duration(seconds: 4));
    expect(probes, 1);
    await tester.pump(const Duration(seconds: 1));
    expect(probes, 2);
    expect(connection.isBlocked, isFalse);
  });

  testWidgets(
    'offline recovery polls the network without probing while offline',
    (tester) async {
      available = false;
      await connection.check();
      await tester.pump(const Duration(seconds: 5));
      expect(probes, 0);
      expect(connection.issue, ConnectionIssue.offline);

      available = true;
      await tester.pump(const Duration(seconds: 5));
      expect(probes, 1);
      expect(connection.isBlocked, isFalse);
    },
  );

  testWidgets('backgrounding and disposal cancel scheduled recovery', (
    tester,
  ) async {
    connection.start();
    await tester.pump();
    connection.reportFailure();
    connection.setAppActive(false);
    changes.add(true);
    await tester.pump(const Duration(seconds: 20));
    expect(probes, 0);
    connection.setAppActive(true);
    await tester.pump(const Duration(seconds: 5));
    expect(probes, 1);
    expect(connection.isBlocked, isFalse);

    connection.reportFailure();
    connection.dispose();
    connection = ConnectionProvider(
      checkNetwork: () async => true,
      networkChanges: const Stream.empty(),
      probe: () async {},
    );
    await tester.pump(const Duration(seconds: 20));
    expect(probes, 1);
  });

  testWidgets('a stale failed probe cannot hide a successful API recovery', (
    tester,
  ) async {
    final response = Completer<void>();
    probe = () => response.future;
    connection.reportFailure();
    await tester.pump(const Duration(seconds: 5));
    expect(probes, 1);
    connection.reportReachable();
    response.completeError(StateError('Late failed probe'));
    await tester.pump();
    expect(connection.isBlocked, isFalse);
    await tester.pump(const Duration(seconds: 20));
    expect(probes, 1);
  });

  test('switching from Wi-Fi to mobile retries a blocked connection without an offline event', () async {
    connection.start();
    await Future<void>.delayed(Duration.zero);
    connection.reportFailure();
    changes.add(true);
    await Future<void>.delayed(Duration.zero);
    expect(connection.isBlocked, isFalse);
    expect(probes, 1);
  });

  test(
    'offline launch and retry keep the page blocked without an API call',
    () async {
      available = false;
      connection.start();
      await Future<void>.delayed(Duration.zero);
      expect(connection.issue, ConnectionIssue.offline);
      await connection.retry();
      expect(connection.issue, ConnectionIssue.offline);
      expect(connection.retryFailed, isTrue);
      expect(connection.isChecking, isFalse);
      expect(probes, 0);
    },
  );

  test(
    'reconnection verifies API access before releasing waiting reads',
    () async {
      available = false;
      connection.start();
      await Future<void>.delayed(Duration.zero);
      final waiting = connection.whenConnected;
      final response = Completer<void>();
      probe = () => response.future;
      available = true;
      changes.add(true);
      await Future<void>.delayed(Duration.zero);
      expect(connection.isBlocked, isTrue);
      expect(connection.isChecking, isTrue);
      response.complete();
      expect(await waiting, isTrue);
      await Future<void>.delayed(Duration.zero);
      expect(connection.isBlocked, isFalse);
      expect(probes, 1);
    },
  );

  test(
    'a network interface alone does not dismiss an unreachable API',
    () async {
      connection.reportFailure();
      probe = () async => throw StateError('Unavailable server');
      await connection.retry();
      expect(connection.issue, ConnectionIssue.unreachable);
      expect(connection.retryFailed, isTrue);
      probe = () async {};
      await connection.retry();
      expect(connection.isBlocked, isFalse);
      expect(connection.retryFailed, isFalse);
    },
  );

  test(
    'retry is single flight and a late response cannot override network loss',
    () async {
      connection.start();
      await Future<void>.delayed(Duration.zero);
      connection.reportFailure();
      final response = Completer<void>();
      probe = () => response.future;
      final first = connection.retry();
      final second = connection.retry();
      await Future<void>.delayed(Duration.zero);
      expect(probes, 1);
      available = false;
      changes.add(false);
      await Future<void>.delayed(Duration.zero);
      response.complete();
      await Future.wait([first, second]);
      expect(connection.issue, ConnectionIssue.offline);
      connection.reportReachable();
      expect(connection.issue, ConnectionIssue.offline);
    },
  );

  test(
    'a network flap during a probe schedules a fresh verification',
    () async {
      connection.start();
      await Future<void>.delayed(Duration.zero);
      connection.reportFailure();
      final response = Completer<void>();
      probe = () => probes == 1 ? response.future : Future.value();
      final pending = connection.retry();
      await Future<void>.delayed(Duration.zero);
      available = false;
      changes.add(false);
      await Future<void>.delayed(Duration.zero);
      available = true;
      changes.add(true);
      await Future<void>.delayed(Duration.zero);
      response.complete();
      await pending;
      await Future<void>.delayed(Duration.zero);
      expect(connection.isBlocked, isFalse);
      expect(probes, 2);
    },
  );

  test(
    'platform check failures do not masquerade as loss of internet',
    () async {
      final unsupported = ConnectionProvider(
        checkNetwork: () async => throw UnsupportedError('No platform'),
        networkChanges: const Stream.empty(),
        probe: () async {},
      );
      addTearDown(unsupported.dispose);
      await unsupported.check();
      expect(unsupported.isBlocked, isFalse);
      unsupported.reportFailure();
      expect(unsupported.issue, ConnectionIssue.unreachable);
    },
  );

  test(
    'disposal releases queued reads without claiming connectivity',
    () async {
      final disposed = ConnectionProvider(
        checkNetwork: () async => false,
        networkChanges: const Stream.empty(),
        probe: () async {},
      );
      disposed.reportFailure();
      final waiting = disposed.whenConnected;
      disposed.dispose();
      expect(await waiting, isFalse);
      expect(await disposed.whenConnected, isFalse);
      await disposed.retry();
    },
  );
}

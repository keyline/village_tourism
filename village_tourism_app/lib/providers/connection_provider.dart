import 'dart:async';

import 'package:flutter/foundation.dart';

enum ConnectionIssue { offline, unreachable }

class ConnectionProvider extends ChangeNotifier {
  ConnectionProvider({
    required this._checkNetwork,
    required this._networkChanges,
    required this._probe,
  });

  final Future<bool> Function() _checkNetwork;
  final Stream<bool> _networkChanges;
  final Future<void> Function() _probe;
  StreamSubscription<bool>? _subscription;
  Completer<bool>? _connected;
  Future<void>? _retry;
  bool? _hasNetwork;
  bool _disposed = false;
  int _revision = 0;
  ConnectionIssue? _issue;
  bool _checking = false;
  bool _retryFailed = false;
  bool _retryRequested = false;

  ConnectionIssue? get issue => _issue;
  bool get isBlocked => _issue != null;
  bool get isChecking => _checking;
  bool get retryFailed => _retryFailed;
  Future<bool> get whenConnected => _disposed
      ? Future.value(false)
      : !isBlocked
      ? Future.value(true)
      : (_connected ??= Completer<bool>()).future;

  void start() {
    if (_subscription != null || _disposed) return;
    _subscription = _networkChanges.listen(
      _networkChanged,
      onError: (Object _) {},
    );
    unawaited(check());
  }

  void _networkChanged(bool available) {
    if (_disposed) return;
    if (_hasNetwork != available) {
      _hasNetwork = available;
      _revision++;
    }
    if (!available) {
      _setIssue(ConnectionIssue.offline);
    } else if (isBlocked) {
      if (_checking) {
        _retryRequested = true;
      } else {
        unawaited(retry());
      }
    }
  }

  Future<void> check() async {
    final revision = _revision;
    try {
      final available = await _checkNetwork();
      if (_disposed || revision != _revision) return;
      _networkChanged(available);
      if (available && isBlocked) await retry();
    } catch (_) {
      // API failures still detect unreachable connections if platform checks fail.
    }
  }

  void reportFailure() {
    if (_disposed) return;
    _setIssue(
      _hasNetwork == false
          ? ConnectionIssue.offline
          : ConnectionIssue.unreachable,
    );
  }

  void reportReachable() {
    if (_disposed || _hasNetwork == false) return;
    if (!isBlocked) return;
    _issue = null;
    _retryFailed = false;
    _connected?.complete(true);
    _connected = null;
    notifyListeners();
  }

  void _setIssue(ConnectionIssue value) {
    if (_issue == value) return;
    _issue = value;
    _retryFailed = false;
    notifyListeners();
  }

  Future<void> retry() => _disposed
      ? Future.value()
      : _retry ??= _verifyConnection().whenComplete(() {
          _retry = null;
          if (_retryRequested && !_disposed) {
            _retryRequested = false;
            if (isBlocked) unawaited(retry());
          }
        });

  Future<void> _verifyConnection() async {
    _checking = true;
    _retryFailed = false;
    notifyListeners();
    final revision = _revision;
    try {
      final available = await _checkNetwork();
      if (_disposed || revision != _revision) return;
      _hasNetwork = available;
      if (!available) {
        _setIssue(ConnectionIssue.offline);
        _retryFailed = true;
        return;
      }
      await _probe();
      if (_disposed || revision != _revision) return;
      reportReachable();
    } catch (_) {
      if (!_disposed && revision == _revision) {
        reportFailure();
        _retryFailed = true;
      }
    } finally {
      if (!_disposed) {
        _checking = false;
        notifyListeners();
      }
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _subscription?.cancel();
    _connected?.complete(false);
    _connected = null;
    super.dispose();
  }
}

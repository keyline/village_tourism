import 'dart:async';
import 'dart:math';

import 'package:flutter/widgets.dart';

import '../data/notification_repository.dart';
import '../data/push_device_repository.dart';
import '../models/app_notification.dart';
import '../service/push_messaging.dart';
import '../service/villager_session_store.dart';
import 'app_session_provider.dart';

class PushNotificationsProvider extends ChangeNotifier
    with WidgetsBindingObserver {
  PushNotificationsProvider(
    this.session,
    this.devices,
    this.notifications, {
    this.messaging,
    this.requestPermission,
    VillagerSessionStore? installationStore,
  }) : _installationStore =
           installationStore ??
           VillagerSessionStore(key: 'setu.push.installation') {
    if (messaging == null) return;
    session.addListener(_sessionChanged);
    session.tourist.addListener(_sessionChanged);
    session.villager.addListener(_sessionChanged);
    WidgetsBinding.instance.addObserver(this);
    _registrations = messaging!.registrations.listen(
      _registered,
      onError: (Object _) => _retryLater(),
    );
    _opens = messaging!.openedMessages.listen(_opened, onError: (Object _) {});
    _foreground = messaging!.foregroundMessages.listen(
      _received,
      onError: (Object _) {},
    );
    unawaited(_initialMessage());
    _sessionChanged();
  }

  final AppSessionProvider session;
  final PushDeviceRepository devices;
  final NotificationRepository notifications;
  final PushMessaging? messaging;
  final Future<void> Function()? requestPermission;
  final VillagerSessionStore _installationStore;
  StreamSubscription<String>? _registrations;
  StreamSubscription<Map<String, dynamic>>? _opens;
  StreamSubscription<ForegroundPushMessage>? _foreground;
  final Set<String> _foregroundIds = {};
  Future<void> _pending = Future.value();
  Timer? _retry;
  String? _installationKey;
  String? _token;
  String? _fid;
  String? _bindingId;
  String? _successfulFid;
  bool _host = false;
  bool _profileReady = false;
  bool _permissionGranted = false;
  bool _permissionRequested = false;
  bool _disposed = false;
  bool _active = true;
  int _generation = 0;
  int _retryCount = 0;
  Map<String, dynamic>? _pendingOpen;
  AppNotification? _destination;
  String? _lastOpened;

  AppNotification? takeDestination() {
    final item = _destination;
    _destination = null;
    return item;
  }

  Future<void> _initialMessage() async {
    try {
      final data = await messaging!.initialMessage();
      if (!_disposed && data != null) _opened(data);
    } catch (_) {
      // The inbox remains available when Firebase cannot restore a message.
    }
  }

  void _sessionChanged() {
    if (_disposed) return;
    final host = session.isVillager;
    final token = host
        ? session.villager.accessToken
        : session.isTourist
        ? session.tourist.accessToken
        : null;
    final ready = !host || session.villager.application != null;
    if (_token == token && _host == host && _profileReady == ready) return;
    final oldToken = _token;
    final oldHost = _host;
    _generation++;
    _token = token;
    _host = host;
    _profileReady = ready;
    _permissionGranted = false;
    _bindingId = null;
    _successfulFid = null;
    _destination = null;
    _foregroundIds.clear();
    _retry?.cancel();
    _retryCount = 0;
    if (oldToken != null && (oldToken != token || oldHost != host)) {
      _pendingOpen = null;
      _lastOpened = null;
      _enqueue(() async {
        try {
          await messaging!.clearForeground();
        } catch (_) {}
        try {
          final key = await _key();
          await devices.remove(oldToken, host: oldHost, installationKey: key);
        } catch (_) {
          // Server session revocation independently invalidates this binding.
        }
        try {
          await messaging!.unregister().timeout(const Duration(seconds: 20));
        } catch (_) {}
      });
    }
    if (token != null && ready) unawaited(refresh());
  }

  Future<String> _key() async {
    if (_installationKey != null) return _installationKey!;
    final saved = await _installationStore.readToken();
    if (saved != null && RegExp(r'^[a-f0-9]{64}$').hasMatch(saved)) {
      return _installationKey = saved;
    }
    final random = Random.secure();
    final key = List.generate(
      32,
      (_) => random.nextInt(256).toRadixString(16).padLeft(2, '0'),
    ).join();
    await _installationStore.writeToken(key);
    return _installationKey = key;
  }

  bool _current(int generation) => !_disposed && generation == _generation;

  Future<void> _enqueue(Future<void> Function() action) {
    final next = _pending.then((_) async {
      if (!_disposed) await action();
    });
    _pending = next.catchError((Object _) {
      _retryLater();
    });
    return _pending;
  }

  Future<void> refresh() {
    if (_disposed || messaging == null || _token == null || !_profileReady) {
      return Future.value();
    }
    final generation = _generation;
    return _enqueue(() async {
      if (!_current(generation)) return;
      if (!_permissionRequested && _active) {
        _permissionRequested = true;
        await requestPermission?.call();
        if (!_current(generation)) return;
      }
      final allowed = await messaging!.register().timeout(
        const Duration(seconds: 20),
      );
      if (!_current(generation)) return;
      _permissionGranted = allowed;
      if (!allowed) {
        _bindingId = null;
        _successfulFid = null;
        await devices.remove(
          _token!,
          host: _host,
          installationKey: await _key(),
        );
        return;
      }
      if (_fid != null) _registered(_fid!);
    });
  }

  void _registered(String fid) {
    if (_disposed || !RegExp(r'^[A-Za-z0-9_-]{22}$').hasMatch(fid)) return;
    _fid = fid;
    if (_token == null || !_profileReady || !_permissionGranted) return;
    final generation = _generation;
    final token = _token!;
    final host = _host;
    _enqueue(() async {
      if (!_current(generation) || !_permissionGranted || fid != _fid) return;
      if (_successfulFid == fid) {
        await _resolveOpen();
        return;
      }
      final binding = await devices.register(
        token,
        host: host,
        installationKey: await _key(),
        fid: fid,
        platform: messaging!.platform,
      );
      if (!_current(generation)) return;
      _bindingId = binding;
      if (binding == null) {
        _retryLater();
        return;
      }
      _successfulFid = fid;
      _retryCount = 0;
      _retry?.cancel();
      await _resolveOpen();
    });
  }

  void _retryLater() {
    if (_disposed || !_active || _token == null || _retry?.isActive == true) {
      return;
    }
    final seconds = const [15, 60, 300][_retryCount.clamp(0, 2)];
    _retryCount++;
    _retry = Timer(Duration(seconds: seconds), () => unawaited(refresh()));
  }

  void _opened(Map<String, dynamic> data) {
    if (_disposed ||
        data['notification_id'] is! String ||
        data['binding_id'] is! String) {
      return;
    }
    _pendingOpen = Map.of(data);
    _enqueue(_resolveOpen);
  }

  void _received(ForegroundPushMessage message) {
    final generation = _generation;
    _enqueue(() async {
      final id = message.data['notification_id'];
      if (!_current(generation) ||
          !_active ||
          messaging!.platform != 'android' ||
          _token == null ||
          !_permissionGranted ||
          _bindingId == null ||
          message.data['binding_id'] != _bindingId ||
          id is! String ||
          !RegExp(
            r'^[a-fA-F0-9]{8}-[a-fA-F0-9]{4}-[a-fA-F0-9]{4}-[a-fA-F0-9]{4}-[a-fA-F0-9]{12}$',
          ).hasMatch(id) ||
          _foregroundIds.contains(id)) {
        return;
      }
      try {
        await messaging!.showForeground(message);
        if (!_current(generation) || !_active) {
          await messaging!.clearForeground();
          return;
        }
        _foregroundIds.add(id);
        if (_foregroundIds.length > 100) {
          _foregroundIds.remove(_foregroundIds.first);
        }
      } catch (_) {
        debugPrint('Foreground notification could not be displayed.');
      }
    });
  }

  Future<void> _resolveOpen() async {
    final data = _pendingOpen;
    final token = _token;
    if (data == null || token == null || _bindingId == null) return;
    if (data['binding_id'] != _bindingId) {
      _pendingOpen = null;
      return;
    }
    final id = data['notification_id'] as String;
    if (!RegExp(
          r'^[a-fA-F0-9]{8}-[a-fA-F0-9]{4}-[a-fA-F0-9]{4}-[a-fA-F0-9]{4}-[a-fA-F0-9]{12}$',
        ).hasMatch(id) ||
        id == _lastOpened) {
      _pendingOpen = null;
      return;
    }
    final generation = _generation;
    try {
      final result = await notifications.markRead(token, id, host: _host);
      if (!_current(generation) || !identical(data, _pendingOpen)) return;
      _pendingOpen = null;
      _lastOpened = id;
      _destination = result.item;
      notifyListeners();
    } catch (_) {
      // Retry authenticated lookup after connectivity recovers or the app resumes.
      _retryLater();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _active = state == AppLifecycleState.resumed;
    if (_active) {
      _successfulFid = null;
      unawaited(refresh());
    } else {
      _retry?.cancel();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _generation++;
    _retry?.cancel();
    _registrations?.cancel();
    _opens?.cancel();
    _foreground?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    session.removeListener(_sessionChanged);
    session.tourist.removeListener(_sessionChanged);
    session.villager.removeListener(_sessionChanged);
    super.dispose();
  }
}

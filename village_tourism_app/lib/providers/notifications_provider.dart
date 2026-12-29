import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/widgets.dart';

import '../data/notification_repository.dart';
import '../models/app_notification.dart';
import '../service/api_error.dart';
import 'app_session_provider.dart';

class NotificationsProvider extends ChangeNotifier with WidgetsBindingObserver {
  NotificationsProvider(
    this.session,
    this.repository, {
    Stream<void>? pushUpdates,
    this._requestPushPermission,
  }) {
    session.addListener(_sessionChanged);
    session.tourist.addListener(_sessionChanged);
    session.villager.addListener(_sessionChanged);
    WidgetsBinding.instance.addObserver(this);
    _sessionChanged();
    _pushSubscription = pushUpdates?.listen(
      (_) => unawaited(load(refresh: true)),
      onError: (Object _) {
        debugPrint('Push notification updates are unavailable.');
      },
    );
  }

  final AppSessionProvider session;
  final NotificationRepository repository;
  final Future<void> Function()? _requestPushPermission;
  StreamSubscription<void>? _pushSubscription;
  String? _token;
  bool _host = false;
  bool _disposed = false;
  int _generation = 0;
  int _revision = 0;
  bool _loading = false;
  bool _loaded = false;
  bool _mutating = false;
  bool _unreadOnly = false;
  String? _error;
  List<AppNotification> _items = [];
  int _page = 0;
  int _lastPage = 1;
  int _unreadCount = 0;

  List<AppNotification> get items => List.unmodifiable(_items);
  String get account => _token == null
      ? ''
      : _host
      ? 'villager:${session.villager.verifiedPhone}'
      : 'tourist:${session.tourist.profile?.email}';
  bool get isLoading => _loading;
  bool get hasLoaded => _loaded;
  bool get isUpdating => _mutating;
  bool get unreadOnly => _unreadOnly;
  String? get error => _error;
  int get unreadCount => _unreadCount;
  int get sessionVersion => _generation;
  bool get hasMore => _loaded && _page < _lastPage;

  Future<void> requestPushPermission() async {
    if (_disposed || _token == null) return;
    await _requestPushPermission?.call();
  }

  void _sessionChanged() {
    final host = session.isVillager;
    final token = host
        ? session.villager.accessToken
        : session.isTourist
        ? session.tourist.accessToken
        : null;
    if (token == _token && host == _host) return;
    _generation++;
    _revision++;
    _token = token;
    _host = host;
    _items = [];
    _unreadCount = 0;
    _page = 0;
    _lastPage = 1;
    _error = null;
    _loading = false;
    _loaded = false;
    _mutating = false;
    _unreadOnly = false;
    _notify();
    if (token != null) scheduleMicrotask(() => load(refresh: true));
  }

  bool _current(int generation) => !_disposed && generation == _generation;
  void _notify() {
    if (!_disposed) notifyListeners();
  }

  void _failed(Object error, int generation) {
    if (!_current(generation)) return;
    _error = apiErrorMessage(error);
    if (error is DioException &&
        [401, 403].contains(error.response?.statusCode)) {
      if (_host) {
        session.villager.signOut();
      } else {
        session.tourist.signOut();
      }
    }
  }

  Future<void> load({bool refresh = false}) async {
    if (_disposed ||
        _token == null ||
        _mutating ||
        (_loading && !refresh) ||
        (!refresh && _loaded && !hasMore)) {
      return;
    }
    final generation = _generation;
    final revision = ++_revision;
    final token = _token!;
    final host = _host;
    _loading = true;
    _error = null;
    _notify();
    try {
      final result = await repository.fetchInbox(
        token,
        host: host,
        page: refresh ? 1 : _page + 1,
        unread: _unreadOnly,
      );
      if (!_current(generation) || revision != _revision) return;
      final combined = [if (!refresh) ..._items, ...result.items];
      _items = {for (final item in combined) item.id: item}.values.toList();
      _page = result.page;
      _lastPage = result.lastPage;
      _unreadCount = result.unreadCount;
      _loaded = true;
    } catch (error) {
      if (_current(generation) && revision == _revision) {
        _failed(error, generation);
      }
    } finally {
      if (_current(generation) && revision == _revision) {
        _loading = false;
        _notify();
      }
    }
  }

  Future<void> filterUnread(bool unread) async {
    if (_mutating || _unreadOnly == unread) return;
    _unreadOnly = unread;
    _items = [];
    _loaded = false;
    _page = 0;
    _lastPage = 1;
    await load(refresh: true);
  }

  Future<bool> markRead(AppNotification item) => _mark(item);
  Future<bool> markAllRead() => _mark(null);

  Future<bool> _mark(AppNotification? item) async {
    if (_token == null || _mutating || _disposed) return false;
    if (item?.isRead == true) return true;
    final generation = _generation;
    final token = _token!;
    final host = _host;
    _revision++;
    _loading = false;
    _mutating = true;
    _error = null;
    _notify();
    try {
      if (item == null) {
        final count = await repository.markAllRead(token, host: host);
        if (!_current(generation)) return false;
        _unreadCount = count;
        _items = _items.map((entry) => entry.asRead(DateTime.now())).toList();
      } else {
        final result = await repository.markRead(token, item.id, host: host);
        if (!_current(generation)) return false;
        _unreadCount = result.unreadCount;
        _items = _items
            .map((entry) => entry.id == item.id ? result.item : entry)
            .toList();
      }
      if (_unreadOnly) _items.removeWhere((entry) => entry.isRead);
      return true;
    } catch (error) {
      _failed(error, generation);
      return false;
    } finally {
      if (_current(generation)) {
        _mutating = false;
        _notify();
        // Reading changes page offsets in the unread view.
        if (_unreadOnly && _error == null) unawaited(load(refresh: true));
      }
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) unawaited(load(refresh: true));
  }

  @override
  void dispose() {
    _disposed = true;
    _pushSubscription?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    session.removeListener(_sessionChanged);
    session.tourist.removeListener(_sessionChanged);
    session.villager.removeListener(_sessionChanged);
    super.dispose();
  }
}

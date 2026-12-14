import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../data/enquiry_repository.dart';
import '../models/enquiry.dart';
import '../service/api_error.dart';
import 'app_session_provider.dart';

class EnquiryProvider extends ChangeNotifier {
  EnquiryProvider(this._session, this._repository) {
    _session.addListener(_sessionChanged);
    _sessionChanged();
  }

  final AppSessionProvider _session;
  final EnquiryRepository _repository;
  String? _token;
  bool _host = false;
  bool _disposed = false;
  int _generation = 0;
  int _loadRevision = 0;
  bool _loading = false;
  bool _loaded = false;
  String? _error;
  List<Enquiry> _items = [];
  int _page = 0;
  int _lastPage = 1;
  int _total = 0;

  List<Enquiry> get items => List.unmodifiable(_items);
  bool get isLoading => _loading;
  bool get hasLoaded => _loaded;
  String? get error => _error;
  int get total => _total;
  bool get hasMore => _loaded && _page < _lastPage;

  void _sessionChanged() {
    final host = _session.isVillager && _session.villager.isApproved;
    final token = host
        ? _session.villager.accessToken
        : _session.isTourist
        ? _session.tourist.accessToken
        : null;
    if (token == _token && host == _host) return;
    _generation++;
    _loadRevision++;
    _token = token;
    _host = host;
    _items = [];
    _total = 0;
    _page = 0;
    _lastPage = 1;
    _error = null;
    _loading = false;
    _loaded = false;
    _notify();
    if (token != null) scheduleMicrotask(() => load(refresh: true));
  }

  bool _current(int generation) => !_disposed && generation == _generation;
  void _notify() {
    if (!_disposed) notifyListeners();
  }

  void _failed(Object error, int generation) {
    if (!_current(generation)) return;
    if (error is DioException &&
        [401, 403].contains(error.response?.statusCode)) {
      if (_host) {
        _session.villager.signOut();
      } else {
        _session.tourist.signOut();
      }
    }
  }

  Future<void> load({bool refresh = false}) async {
    if (_disposed ||
        _token == null ||
        (_loading && !refresh) ||
        (!refresh && !hasMore && _loaded)) {
      return;
    }
    final generation = _generation;
    final revision = ++_loadRevision;
    final token = _token!;
    final host = _host;
    _loading = true;
    _error = null;
    _notify();
    try {
      final result = await _repository.fetchInbox(
        token,
        host: host,
        page: refresh ? 1 : _page + 1,
      );
      if (!_current(generation) || revision != _loadRevision) return;
      final combined = [if (!refresh) ..._items, ...result.items];
      _items = {for (final item in combined) item.id: item}.values.toList()
        ..sort((a, b) => b.id.compareTo(a.id));
      _page = result.page;
      _lastPage = result.lastPage;
      _total = result.total;
      _loaded = true;
    } catch (error) {
      if (_current(generation) && revision == _loadRevision) {
        _error = apiErrorMessage(error);
        _failed(error, generation);
      }
    } finally {
      if (_current(generation) && revision == _loadRevision) {
        _loading = false;
        _notify();
      }
    }
  }

  Future<Enquiry> fetchEnquiry(int id, {required bool host}) async {
    final generation = _generation;
    final token = _token;
    if (token == null || _host != host) {
      throw StateError('Please sign in again.');
    }
    try {
      final result = await _repository.fetchEnquiry(token, id, host: host);
      if (!_current(generation)) throw StateError('This session has ended.');
      return result;
    } catch (error) {
      _failed(error, generation);
      rethrow;
    }
  }

  Future<Enquiry> submit({
    required String module,
    required int contentId,
    required String name,
    required String phone,
    required String message,
    required String requestKey,
  }) async {
    final generation = _generation;
    final token = _token;
    if (token == null || _host) {
      throw StateError('Please sign in to send an enquiry.');
    }
    try {
      final result = await _repository.submit(
        token,
        module: module,
        contentId: contentId,
        name: name,
        phone: phone,
        message: message,
        requestKey: requestKey,
      );
      if (!_current(generation)) throw StateError('This session has ended.');
      _loadRevision++;
      _loading = false;
      _error = null;
      if (!_items.any((item) => item.id == result.id)) {
        _items = [result, ..._items];
        _total++;
      }
      _notify();
      unawaited(load(refresh: true));
      return result;
    } catch (error) {
      _failed(error, generation);
      rethrow;
    }
  }

  Future<Enquiry> reply(int id, String message) async {
    final generation = _generation;
    final token = _token;
    if (token == null || !_host) {
      throw StateError('Please sign in as an approved host to reply.');
    }
    try {
      final result = await _repository.reply(token, id, message);
      if (!_current(generation)) throw StateError('This session has ended.');
      _loadRevision++;
      _loading = false;
      _error = null;
      _items = [for (final item in _items) item.id == id ? result : item];
      _notify();
      unawaited(load(refresh: true));
      return result;
    } catch (error) {
      _failed(error, generation);
      rethrow;
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _session.removeListener(_sessionChanged);
    super.dispose();
  }
}

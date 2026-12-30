import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../data/villager_content_repository.dart';
import '../models/villager_content.dart';
import '../models/listing_coordinates.dart';
import '../service/api_error.dart';
import 'villager_onboarding_provider.dart';

class VillagerContentProvider extends ChangeNotifier {
  VillagerContentProvider(this._session, this._repository) {
    _session.addListener(_sessionChanged);
    _sessionChanged();
  }
  final VillagerOnboardingProvider _session;
  final VillagerContentRepository _repository;
  String? _identity;
  int _revision = 0;
  bool _disposed = false;
  bool _loading = false;
  List<ContentSection> _modules = const [];
  String? _error;
  List<ContentSection> get modules => _modules;
  bool get loading => _loading;
  String? get error => _error;
  bool get canManage => _identity != null;
  int count(String status) =>
      _modules.fold(0, (sum, item) => sum + (item.counts[status] ?? 0));

  void _sessionChanged() {
    final identity = _session.isApproved ? _session.accessToken : null;
    if (_identity == identity) return;
    _identity = identity;
    _revision++;
    _modules = const [];
    _error = null;
    _loading = false;
    if (identity != null) unawaited(loadModules());
    _notify();
  }

  Future<T> _authorized<T>(Future<T> Function(String token) action) async {
    final token = _identity;
    final revision = _revision;
    if (token == null) {
      throw StateError('Your enterprise profile must be approved first.');
    }
    try {
      final result = await action(token);
      if (_disposed || revision != _revision) {
        throw StateError('This session has ended.');
      }
      return result;
    } catch (error) {
      if (!_disposed &&
          revision == _revision &&
          error is DioException &&
          [401, 403].contains(error.response?.statusCode)) {
        _session.signOut();
      }
      rethrow;
    }
  }

  Future<void> loadModules() async {
    if (_loading || _identity == null) return;
    final revision = _revision;
    _loading = true;
    _error = null;
    _notify();
    try {
      final modules = await _authorized(_repository.fetchModules);
      _modules = List.unmodifiable(modules);
    } catch (error) {
      if (!_disposed && revision == _revision) _error = apiErrorMessage(error);
    } finally {
      if (!_disposed && revision == _revision) {
        _loading = false;
        _notify();
      }
    }
  }

  Future<ContentFormDefinition> options(String module) =>
      _authorized((token) => _repository.fetchOptions(token, module));
  Future<ListingMapCenter> mapCenter(Map<String, dynamic> area) =>
      _authorized((token) => _repository.fetchMapCenter(token, area));
  Future<Uint8List> locationMap(
    ListingCoordinates point,
    int zoom, {
    int height = 240,
  }) => _authorized(
    (token) => _repository.fetchLocationMap(token, point, zoom, height: height),
  );
  Future<List<VillagerContentRecord>> records(String module) =>
      _authorized((token) => _repository.fetchRecords(token, module));
  Future<VillagerContentRecord> record(String module, int id) =>
      _authorized((token) => _repository.fetchRecord(token, module, id));
  Future<Uint8List> photo(
    String module,
    int id,
    int photoId, {
    bool thumbnail = true,
  }) => _authorized(
    (token) =>
        _repository.photo(token, module, id, photoId, thumbnail: thumbnail),
  );

  Future<VillagerContentRecord> save(
    String module,
    Map<String, dynamic> values, {
    VillagerContentRecord? original,
    List<String> photos = const [],
    List<String> photoDescriptions = const [],
    List<int> removedPhotoIds = const [],
    Map<int, String> existingPhotoDescriptions = const {},
  }) async {
    final record = await _authorized(
      (token) => _repository.save(
        token,
        module,
        values,
        id: original?.id,
        version: original?.version,
        reactivate: original?.status == ContentStatus.deactivated,
        photos: photos,
        photoDescriptions: photoDescriptions,
        removedPhotoIds: removedPhotoIds,
        existingPhotoDescriptions: existingPhotoDescriptions,
      ),
    );
    unawaited(loadModules());
    return record;
  }

  Future<void> deactivate(VillagerContentRecord record) async {
    await _authorized((token) => _repository.deactivate(token, record));
    unawaited(loadModules());
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _revision++;
    _session.removeListener(_sessionChanged);
    super.dispose();
  }
}

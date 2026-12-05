import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../data/villager_repository.dart';
import '../models/villager_registration_options.dart';
import '../service/api_error.dart';

class VillagerRegistrationOptionsProvider extends ChangeNotifier {
  VillagerRegistrationOptionsProvider(this._repository);
  final VillagerRepository _repository;
  VillagerRegistrationOptions? options;
  String? error;
  bool authenticationFailed = false;
  Future<void>? _request;
  int _revision = 0;
  bool _disposed = false;
  bool get isLoading => _request != null;

  Future<void> load(String token) {
    if (_request != null) return _request!;
    error = null;
    authenticationFailed = false;
    _request = _fetch(token, _revision);
    notifyListeners();
    return _request!;
  }

  Future<void> _fetch(String token, int revision) async {
    try {
      final result = await _repository.fetchRegistrationOptions(token);
      if (!_disposed && revision == _revision) options = result;
    } catch (failure) {
      if (!_disposed && revision == _revision) {
        options = null;
        error = apiErrorMessage(failure);
        authenticationFailed =
            failure is DioException &&
            [401, 403].contains(failure.response?.statusCode);
      }
    } finally {
      if (!_disposed && revision == _revision) {
        _request = null;
        notifyListeners();
      }
    }
  }

  void clear() {
    _revision++;
    _request = null;
    options = null;
    error = null;
    authenticationFailed = false;
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _revision++;
    super.dispose();
  }
}

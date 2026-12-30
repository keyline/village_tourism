import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/app_update_policy.dart';

class AppUpdateProvider extends ChangeNotifier {
  AppUpdateProvider({
    required this.platform,
    required this.loadVersion,
    required this.loadPolicy,
    this.preferences,
    DateTime Function()? now,
  }) : _now = now ?? DateTime.now;

  final MobilePlatform? platform;
  final Future<String> Function() loadVersion;
  final Future<AppUpdatePolicy> Function(MobilePlatform) loadPolicy;
  SharedPreferences? preferences;
  final DateTime Function() _now;
  AppVersion? _installedVersion;
  AppUpdatePolicy? _policy;
  Future<void>? _pending;
  DateTime? _lastAttempt;
  bool _ready = false;
  bool _disposed = false;
  bool _cacheLoaded = false;
  bool _checkFailed = false;

  bool get isReady => _ready;
  bool get isChecking => _pending != null;
  bool get checkFailed => _checkFailed;
  bool get requiresUpdate =>
      _installedVersion != null &&
      (_policy?.requiresUpdate(_installedVersion!) ?? false);
  bool get isBlocked => !_ready || requiresUpdate;
  String? get installedVersion => _installedVersion?.label;
  AppUpdatePolicy? get policy => _policy;
  String get _cacheKey => 'setu.app_update.${platform!.name}';

  Future<void> check({bool force = false}) {
    if (_disposed) return Future.value();
    if (_pending != null) return _pending!;
    if (!force &&
        _lastAttempt != null &&
        _now().difference(_lastAttempt!) < const Duration(minutes: 5)) {
      return Future.value();
    }
    final isRetry = _lastAttempt != null;
    _lastAttempt = _now();
    final pending = _check().whenComplete(() {
      _pending = null;
      if (!_disposed) notifyListeners();
    });
    _pending = pending;
    if (isRetry) notifyListeners();
    return pending;
  }

  Future<void> _check() async {
    _checkFailed = false;
    if (platform == null) {
      _ready = true;
      return;
    }
    try {
      final policyRequest = Future.sync(() => loadPolicy(platform!))
          .timeout(const Duration(seconds: 8));
      // Observe early errors while version and cached policy are being restored.
      policyRequest.ignore();
      _installedVersion ??= AppVersion.parse(
        await loadVersion().timeout(const Duration(seconds: 5)),
      );
      if (_disposed) return;
      if (!_cacheLoaded) {
        _cacheLoaded = true;
        try {
          preferences ??= await SharedPreferences.getInstance().timeout(
            const Duration(seconds: 5),
          );
          final saved = preferences!.getString(_cacheKey);
          if (saved != null) {
            _policy = AppUpdatePolicy.fromJson(
              jsonDecode(saved) as Map<String, dynamic>,
              platform!,
            );
          }
        } catch (_) {
          // Invalid or unavailable local storage does not replace server policy.
        }
      }
      if (_disposed) return;
      if (requiresUpdate) {
        _ready = true;
        notifyListeners();
      }
      final policy = await policyRequest;
      if (_disposed) return;
      _policy = policy;
      try {
        await preferences
            ?.setString(_cacheKey, jsonEncode(policy.toJson()))
            .timeout(const Duration(seconds: 5));
      } catch (_) {
        // Keep enforcing the valid policy even if it cannot be cached.
      }
    } catch (_) {
      // Keep known requirements. Without local version metadata, retry before allowing access.
      _checkFailed = true;
    } finally {
      _ready = _installedVersion != null;
    }
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}

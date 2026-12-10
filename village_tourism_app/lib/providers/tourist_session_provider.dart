import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../data/tourist_repository.dart';
import '../models/tourist_profile.dart';
import '../service/api_error.dart';
import '../service/villager_session_store.dart';

class TouristSessionProvider extends ChangeNotifier {
  TouristSessionProvider({
    TouristRepository? repository,
    this.sessionStore,
    DateTime Function()? now,
  }) : _repository = repository ?? TouristRepository(),
       _now = now ?? DateTime.now;

  static const codeLifetime = Duration(minutes: 5);
  static const resendDelay = Duration(seconds: 30);
  final TouristRepository _repository;
  final VillagerSessionStore? sessionStore;
  final DateTime Function() _now;
  TouristProfile? _profile;
  String? _token;
  String? _pendingEmail;
  Map<String, dynamic>? _challenge;
  DateTime? _issuedAt;
  bool _busy = false;
  bool _restoring = false;
  bool _disposed = false;
  int _revision = 0;
  String? _restoreError;

  TouristProfile? get profile => _profile;
  bool get isSignedIn => _profile != null;
  String? get pendingEmail => _pendingEmail;
  String? get accessToken => _token;
  String? get localCode => _challenge?['local_code'] as String?;
  bool get isBusy => _busy;
  bool get isRestoring => _restoring;
  String? get restoreError => _restoreError;
  bool get codeExpired =>
      _issuedAt == null ||
      !_now().isBefore(
        _issuedAt!.add(
          Duration(seconds: _challenge?['expires_in'] as int? ?? 300),
        ),
      );
  int get resendSeconds => _issuedAt == null
      ? 0
      : (_issuedAt!
                    .add(
                      Duration(
                        seconds: _challenge?['resend_after'] as int? ?? 30,
                      ),
                    )
                    .difference(_now())
                    .inMilliseconds /
                1000)
            .ceil()
            .clamp(0, 300);

  Future<String?> requestCode(String email) async {
    final error = TouristProfile.validateEmail(email);
    if (error != null) return error;
    if (isSignedIn) return 'You are already signed in.';
    if (_busy || _restoring) return 'Please wait and try again.';
    final normalized = email.trim().toLowerCase();
    if (_pendingEmail == normalized && resendSeconds > 0 && !codeExpired) {
      return null;
    }
    final revision = _revision;
    _busy = true;
    _notify();
    try {
      final challenge = await _repository.requestCode(normalized);
      if (!_current(revision)) return 'This session has ended.';
      _challenge = challenge;
      _issuedAt = _now();
      _pendingEmail = normalized;
      _notify();
      return null;
    } catch (error) {
      return apiErrorMessage(error);
    } finally {
      if (_current(revision)) {
        _busy = false;
        _notify();
      }
    }
  }

  Future<bool> resendCode() async {
    if (_pendingEmail == null || resendSeconds > 0) return false;
    return await requestCode(_pendingEmail!) == null;
  }

  Future<String?> verifyCode(String code) async {
    if (_pendingEmail == null) return 'Enter your email to request a code.';
    if (codeExpired) return 'This code has expired. Request another code.';
    if (!RegExp(r'^\d{6}$').hasMatch(code.trim())) {
      return 'Enter the 6-digit code.';
    }
    if (_busy) return 'Please wait and try again.';
    final revision = _revision;
    _busy = true;
    _notify();
    String? issuedToken;
    try {
      final result = await _repository.verifyCode(
        _challenge!['challenge_id'] as String,
        code.trim(),
      );
      issuedToken = result.token;
      if (!_current(revision)) {
        unawaited(_revoke(result.token));
        return 'This session has ended.';
      }
      await sessionStore?.writeToken(result.token);
      if (!_current(revision)) {
        await sessionStore?.clearIfMatches(result.token);
        unawaited(_revoke(result.token));
        return 'This session has ended.';
      }
      _token = result.token;
      _profile = result.profile;
      _pendingEmail = null;
      _challenge = null;
      _issuedAt = null;
      _notify();
      return null;
    } catch (error) {
      if (issuedToken != null) unawaited(_revoke(issuedToken));
      return apiErrorMessage(error);
    } finally {
      if (_current(revision)) {
        _busy = false;
        _notify();
      }
    }
  }

  Future<String?> updateProfile({
    required String name,
    required String phone,
    String? address,
  }) async {
    if (_profile == null || _token == null) {
      return 'Sign in to update your profile.';
    }
    final error =
        TouristProfile.validateName(name) ??
        TouristProfile.validatePhone(phone);
    if (error != null) return error;
    if (_busy) return 'Please wait and try again.';
    final revision = _revision;
    _busy = true;
    _notify();
    try {
      final profile = await _repository.updateProfile(
        _token!,
        name: name.trim(),
        phone: phone.trim(),
        address: address?.trim() ?? _profile!.address,
        version: _profile!.version,
      );
      if (!_current(revision)) return 'This session has ended.';
      _profile = profile;
      _notify();
      return null;
    } catch (error) {
      if (_current(revision)) _authenticationFailed(error);
      return apiErrorMessage(error);
    } finally {
      if (_current(revision)) {
        _busy = false;
        _notify();
      }
    }
  }

  Future<void> restoreSession() async {
    if (_restoring || _busy || isSignedIn || sessionStore == null) return;
    final revision = _revision;
    _restoring = true;
    _restoreError = null;
    _notify();
    try {
      final token = await sessionStore!.readToken();
      if (!_current(revision) || token == null) return;
      final profile = await _repository.fetchProfile(token);
      if (!_current(revision)) return;
      _token = token;
      _profile = profile;
      _notify();
    } catch (error) {
      if (_current(revision)) {
        if (!_authenticationFailed(error)) {
          _restoreError = apiErrorMessage(error);
        }
      }
    } finally {
      if (_current(revision)) {
        _restoring = false;
        _notify();
      }
    }
  }

  Future<void> refreshProfile() async {
    if (_token == null || _busy) return;
    final revision = _revision;
    try {
      final profile = await _repository.fetchProfile(_token!);
      if (_current(revision)) {
        _profile = profile;
        _notify();
      }
    } catch (error) {
      if (_current(revision)) _authenticationFailed(error);
    }
  }

  bool _authenticationFailed(Object error) {
    if (error is DioException &&
        [401, 403].contains(error.response?.statusCode)) {
      signOut();
      return true;
    }
    return false;
  }

  void signOut() {
    final token = _token;
    _revision++;
    _token = null;
    _profile = null;
    _pendingEmail = null;
    _challenge = null;
    _issuedAt = null;
    _busy = false;
    _restoring = false;
    _restoreError = null;
    unawaited(
      sessionStore?.clear().catchError((Object _) {}) ?? Future<void>.value(),
    );
    if (token != null) unawaited(_revoke(token));
    _notify();
  }

  Future<void> _revoke(String token) async {
    try {
      await _repository.signOut(token);
    } catch (_) {
      /* Local logout still clears access if offline. */
    }
  }

  bool _current(int revision) => !_disposed && _revision == revision;
  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _revision++;
    super.dispose();
  }
}

import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../data/villager_repository.dart';
import '../models/village.dart';
import '../models/villager_application.dart';
import '../models/villager_auth.dart';
import '../models/villager_registration.dart';
import '../models/villager_registration_options.dart';
import '../service/api_error.dart';
import '../service/villager_session_store.dart';
import 'villager_registration_options_provider.dart';

class VillagerOnboardingProvider extends ChangeNotifier {
  VillagerOnboardingProvider({
    VillagerRepository? repository,
    this.sessionStore,
    DateTime Function()? now,
    Iterable<Village> Function()? availableVillages,
  }) : _repository = repository ?? VillagerRepository(),
       _now = now ?? DateTime.now,
       _availableVillages = availableVillages ?? (() => const []) {
    _optionsProvider = VillagerRegistrationOptionsProvider(_repository)
      ..addListener(_notify);
  }

  final VillagerRepository _repository;
  final VillagerSessionStore? sessionStore;
  bool _restoring = false;
  bool _mustClearSavedSession = false;
  String? _restoreError;
  bool get isRestoring => _restoring;
  String? get restoreError => _restoreError;
  final DateTime Function() _now;
  final Iterable<Village> Function() _availableVillages;
  final Map<String, ({VillagerOtpChallenge challenge, DateTime issuedAt})>
  _challenges = {};
  String? _token;
  VillagerSession? _session;
  String? _pendingPhone;
  bool _busy = false;
  bool _disposed = false;
  int _revision = 0;
  String? _error;
  late final VillagerRegistrationOptionsProvider _optionsProvider;
  VillagerRegistrationOptions? get registrationOptions =>
      _optionsProvider.options;
  bool get loadingRegistrationOptions => _optionsProvider.isLoading;
  String? get registrationOptionsError => _optionsProvider.error;

  Future<void> loadRegistrationOptions() async {
    if (_token == null) return;
    final revision = _revision;
    await _optionsProvider.load(_token!);
    if (!_disposed &&
        revision == _revision &&
        _optionsProvider.authenticationFailed) {
      signOut();
    }
  }

  String? get accessToken => _token;
  String? get verifiedPhone => _session?.phone;
  String? get pendingPhone => _pendingPhone;
  bool get hasVerifiedPhone => _session != null;
  bool get isApproved => application?.status == VillagerApprovalStatus.approved;
  String get formattedPhone => '+91 ${verifiedPhone ?? _pendingPhone ?? ''}';
  VillagerApplication? get application => _session?.application;
  VillagerRegistration? get draft => application?.registration;
  bool get awaitingApproval =>
      application?.status == VillagerApprovalStatus.pending;
  bool get isBusy => _busy;
  String? get error => _error;
  ({VillagerOtpChallenge challenge, DateTime issuedAt})? get _pending =>
      _challenges[_pendingPhone];
  bool get hasPendingVerification => _pending != null;
  String? get localCode => _pending?.challenge.localCode;
  bool get codeExpired =>
      _pending == null ||
      !_now().isBefore(_pending!.issuedAt.add(_pending!.challenge.expiresIn));
  int get resendSeconds => _pending == null
      ? 0
      : (_pending!.issuedAt
                    .add(_pending!.challenge.resendAfter)
                    .difference(_now())
                    .inMilliseconds /
                1000)
            .ceil()
            .clamp(0, _pending!.challenge.resendAfter.inSeconds);

  Future<void> restoreSession() async {
    final store = sessionStore;
    if (_restoring || _busy || store == null || hasVerifiedPhone) {
      return;
    }
    _restoring = true;
    _restoreError = null;
    final revision = _revision;
    _notify();
    try {
      if (_mustClearSavedSession) {
        await store.clear();
        if (!_disposed && _revision == revision) _mustClearSavedSession = false;
        return;
      }
      final token = await store.readToken();
      if (_disposed || _revision != revision || token == null) return;
      final session = await _repository.fetchSession(token);
      if (_disposed || _revision != revision) return;
      _token = token;
      _setSession(session);
    } catch (error) {
      if (_disposed || _revision != revision) return;
      if (error is DioException &&
          [401, 403].contains(error.response?.statusCode)) {
        try {
          await store.clear();
        } catch (_) {
          if (!_disposed && _revision == revision) {
            _restoreError =
                'Could not clear the saved login. Please try again.';
          }
        }
      } else {
        _restoreError = apiErrorMessage(error);
      }
    } finally {
      _restoring = false;
      _notify();
    }
  }

  Future<String?> requestCode(String phone) async {
    if (hasVerifiedPhone) return 'Sign out to use another mobile number.';
    final validation = VillagerRegistration.validatePhone(phone);
    if (validation != null) return validation;
    final normalized = VillagerRegistration.normalizePhone(phone);
    final cached = _challenges[normalized];
    if (cached != null &&
        _now().isBefore(cached.issuedAt.add(cached.challenge.resendAfter))) {
      _pendingPhone = normalized;
      _notify();
      return null;
    }
    return _run((isCurrent) async {
      final challenge = await _repository.requestCode(normalized);
      if (!isCurrent()) return;
      _pendingPhone = normalized;
      _challenges[normalized] = (challenge: challenge, issuedAt: _now());
    });
  }

  Future<bool> resendCode() async {
    if (!hasPendingVerification || resendSeconds > 0 || _busy) return false;
    return await requestCode(_pendingPhone!) == null;
  }

  Future<String?> verifyCode(String code) async {
    if (!hasPendingVerification || hasVerifiedPhone) {
      return 'Enter your mobile number first.';
    }
    if (codeExpired) return 'This code has expired. Request another code.';
    if (!RegExp(r'^\d{6}$').hasMatch(code.trim())) {
      return 'Enter the 6-digit code.';
    }
    return _run((isCurrent) async {
      final result = await _repository.verifyCode(
        _pending!.challenge.id,
        code.trim(),
      );
      if (!isCurrent()) {
        unawaited(_repository.signOut(result.token).catchError((Object _) {}));
        return;
      }
      try {
        await sessionStore?.writeToken(result.token);
      } catch (_) {
        unawaited(_repository.signOut(result.token).catchError((Object _) {}));
        rethrow;
      }
      if (!isCurrent()) {
        unawaited(_repository.signOut(result.token).catchError((Object _) {}));
        await sessionStore?.clearIfMatches(result.token);
        return;
      }
      _token = result.token;
      _setSession(result.session);
      _challenges.remove(_pendingPhone);
      _pendingPhone = null;
    });
  }

  Future<String?> submitRegistration(VillagerRegistration registration) async {
    if (!hasVerifiedPhone) return 'Verify your mobile number first.';
    if (isApproved) return 'Your profile is already approved.';
    if (awaitingApproval) return 'Your application is already awaiting review.';
    final revision = _revision;
    if (registrationOptions == null || loadingRegistrationOptions) {
      await loadRegistrationOptions();
    }
    if (!hasVerifiedPhone || _revision != revision || _disposed) {
      return 'This session has ended. Please sign in again.';
    }
    if (registrationOptions == null) {
      return registrationOptionsError ?? 'Load the registration options first.';
    }
    final villages = registration.villages;
    final available = _availableVillages().toList();
    final validVillages =
        villages.map((village) => village.id).toSet().length ==
            villages.length &&
        villages.every(
          (village) =>
              village.state.id == registration.village.state.id &&
              village.districtKey == registration.village.districtKey,
        ) &&
        villages.every(
          (village) => available.any(
            (item) =>
                item.id == village.id && item.state.id == village.state.id,
          ),
        );
    final validation =
        VillagerRegistration.validateFirstName(registration.firstName) ??
        VillagerRegistration.validateLastName(registration.lastName) ??
        VillagerRegistration.validatePhone(registration.phone) ??
        registrationOptions!.validateDetails(
          registration.villagerType,
          registration.guideType,
          registration.otherType,
        ) ??
        (!validVillages ? 'Select villages from the available list.' : null);
    if (validation != null) return validation;
    if (VillagerRegistration.normalizePhone(registration.phone) !=
        verifiedPhone) {
      return 'Use the verified mobile number or sign out to use another number.';
    }
    return _run((isCurrent) async {
      final result = await _repository.submitRegistration(
        _token!,
        registration,
        application?.submissionVersion ?? 0,
      );
      if (!isCurrent()) return;
      _setSession(VillagerSession(phone: verifiedPhone!, application: result));
    });
  }

  Future<String?> refreshStatus() async {
    if (_token == null) return 'Please sign in again.';
    return _run((isCurrent) async {
      final session = await _repository.fetchSession(_token!);
      if (isCurrent()) _setSession(session);
    });
  }

  void _setSession(VillagerSession value) {
    if (_disposed) return;
    _session = value;
  }

  Future<String?> _run(
    Future<void> Function(bool Function() isCurrent) action,
  ) async {
    if (_busy || _restoring || _restoreError != null) {
      return 'Please wait while your saved login is checked.';
    }
    _busy = true;
    _error = null;
    final revision = _revision;
    _notify();
    try {
      await action(() => !_disposed && _revision == revision);
      if (_revision != revision || _disposed) {
        return 'This session has ended. Please sign in again.';
      }
      return null;
    } catch (error) {
      if (_revision != revision || _disposed) return 'This session has ended.';
      _error = apiErrorMessage(error);
      if (error is DioException &&
          [401, 403].contains(error.response?.statusCode)) {
        signOut();
      }
      return _error;
    } finally {
      if (_revision == revision) _busy = false;
      _notify();
    }
  }

  void signOut() {
    final token = _token;
    _revision++;
    _token = null;
    _session = null;
    _optionsProvider.clear();
    _restoreError = null;
    final revision = _revision;
    _mustClearSavedSession = sessionStore != null;
    final clearing = sessionStore?.clear();
    if (clearing != null) {
      unawaited(
        clearing.then<void>(
          (_) {
            if (!_disposed && _revision == revision) {
              _mustClearSavedSession = false;
            }
          },
          onError: (Object _) {
            if (_disposed || _revision != revision) return;
            _restoreError =
                'Could not clear the saved login. Please try again.';
            _notify();
          },
        ),
      );
    }
    _pendingPhone = null;
    _busy = false;
    if (token != null) {
      unawaited(_repository.signOut(token).catchError((Object _) {}));
    }
    _notify();
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _revision++;
    _optionsProvider.removeListener(_notify);
    _optionsProvider.dispose();
    super.dispose();
  }
}

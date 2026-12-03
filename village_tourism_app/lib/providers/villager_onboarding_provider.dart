import 'package:flutter/foundation.dart';

import '../data/demo_locations.dart';
import '../models/villager_application.dart';
import '../models/villager_registration.dart';

class VillagerOnboardingProvider extends ChangeNotifier {
  VillagerOnboardingProvider({
    DateTime Function()? now,
    Iterable<VillagerApplication> initialApplications = const [],
  }) : _now = now ?? DateTime.now {
    for (final application in initialApplications) {
      final phone = VillagerRegistration.normalizePhone(
        application.registration.phone,
      );
      _applications[phone] = application;
    }
  }

  // shortcut: Demo phone verification and applications stay in memory; connect SMS and API before release.
  static const demoCode = '123456';
  static const resendDelay = Duration(seconds: 30);
  static const codeLifetime = Duration(minutes: 5);
  final DateTime Function() _now;
  final Map<String, VillagerApplication> _applications = {};
  final Map<String, DateTime> _issuedCodes = {};
  String? _verifiedPhone;
  String? _pendingPhone;

  String? get verifiedPhone => _verifiedPhone;
  String? get pendingPhone => _pendingPhone;
  bool get hasVerifiedPhone => _verifiedPhone != null;
  bool get isApproved => application?.status == VillagerApprovalStatus.approved;
  bool isProfileApproved(String phone) =>
      _applications[VillagerRegistration.normalizePhone(phone)]?.status ==
      VillagerApprovalStatus.approved;
  String get formattedPhone => '+91 ${_verifiedPhone ?? _pendingPhone ?? ''}';
  VillagerApplication? get application => _applications[_verifiedPhone];
  VillagerRegistration? get draft => application?.registration;
  DateTime? get _issuedAt => _issuedCodes[_pendingPhone];
  bool get hasPendingVerification => _pendingPhone != null && _issuedAt != null;
  bool get awaitingApproval =>
      application?.status == VillagerApprovalStatus.pending;
  bool get codeExpired =>
      _issuedAt == null || !_now().isBefore(_issuedAt!.add(codeLifetime));
  int get resendSeconds => _issuedAt == null
      ? 0
      : (_issuedAt!.add(resendDelay).difference(_now()).inMilliseconds / 1000)
            .ceil()
            .clamp(0, resendDelay.inSeconds);

  String? requestCode(String phone) {
    if (hasVerifiedPhone) {
      return 'Switch villager accounts to use another number.';
    }
    final error = VillagerRegistration.validatePhone(phone);
    if (error != null) return error;
    _pendingPhone = VillagerRegistration.normalizePhone(phone);
    if (resendSeconds == 0 || codeExpired) {
      _issuedCodes[_pendingPhone!] = _now();
    }
    notifyListeners();
    return null;
  }

  String? submitRegistration(VillagerRegistration registration) {
    if (!hasVerifiedPhone) return 'Verify your mobile number first.';
    if (isApproved) return 'Your profile is already approved.';
    if (awaitingApproval) return 'Your application is already awaiting review.';
    final village = tourismVillages
        .where(
          (item) =>
              item.id == registration.village.id &&
              item.state.id == registration.village.state.id,
        )
        .firstOrNull;
    final error =
        VillagerRegistration.validateName(registration.name) ??
        VillagerRegistration.validateAddress(registration.address) ??
        VillagerRegistration.validatePhone(registration.phone) ??
        (village == null ? 'Select a village from the available list.' : null);
    if (error != null) return error;
    final phone = VillagerRegistration.normalizePhone(registration.phone);
    if (phone != _verifiedPhone) {
      return 'Use the verified mobile number or switch villager accounts.';
    }
    final details = VillagerRegistration(
      name: registration.name.trim(),
      address: registration.address.trim(),
      phone: phone,
      village: village!,
    );
    _applications[phone] = VillagerApplication(
      registration: details,
      submittedAt: _now(),
    );
    notifyListeners();
    return null;
  }

  bool resendCode() {
    if (!hasPendingVerification || resendSeconds > 0) {
      return false;
    }
    _issuedCodes[_pendingPhone!] = _now();
    notifyListeners();
    return true;
  }

  String? verifyCode(String code) {
    if (!hasPendingVerification || hasVerifiedPhone) {
      return 'Enter your mobile number first.';
    }
    if (codeExpired) return 'This code has expired. Request another code.';
    if (!RegExp(r'^\d{6}$').hasMatch(code.trim())) {
      return 'Enter the 6-digit code.';
    }
    if (code.trim() != demoCode) return 'Incorrect code. Please try again.';
    _verifiedPhone = _pendingPhone;
    _issuedCodes.remove(_pendingPhone);
    _pendingPhone = null;
    notifyListeners();
    return null;
  }

  void signOut() {
    _verifiedPhone = null;
    _pendingPhone = null;
    notifyListeners();
  }
}

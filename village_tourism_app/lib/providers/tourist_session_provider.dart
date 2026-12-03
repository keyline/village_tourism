import 'package:flutter/foundation.dart';

import '../models/tourist_profile.dart';

class TouristSessionProvider extends ChangeNotifier {
  TouristSessionProvider({DateTime Function()? now})
    : _now = now ?? DateTime.now;

  // shortcut: Demo verification is in memory; replace with API authentication before release.
  static const demoCode = '123456';
  static const resendDelay = Duration(seconds: 30);
  static const codeLifetime = Duration(minutes: 5);

  final DateTime Function() _now;
  TouristProfile? _profile;
  String? _pendingEmail;
  DateTime? _issuedAt;

  TouristProfile? get profile => _profile;
  bool get isSignedIn => _profile != null;
  String? get pendingEmail => _pendingEmail;
  bool get codeExpired =>
      _issuedAt == null || !_now().isBefore(_issuedAt!.add(codeLifetime));
  int get resendSeconds {
    if (_issuedAt == null) return 0;
    return (_issuedAt!.add(resendDelay).difference(_now()).inMilliseconds /
            1000)
        .ceil()
        .clamp(0, resendDelay.inSeconds);
  }

  String? requestCode(String email) {
    final error = TouristProfile.validateEmail(email);
    if (error != null) return error;
    if (isSignedIn) return 'You are already signed in.';
    final normalized = email.trim().toLowerCase();
    if (_pendingEmail == normalized && resendSeconds > 0 && !codeExpired) {
      return null;
    }
    _pendingEmail = normalized;
    _issuedAt = _now();
    notifyListeners();
    return null;
  }

  bool resendCode() {
    if (_pendingEmail == null || resendSeconds > 0) return false;
    _issuedAt = _now();
    notifyListeners();
    return true;
  }

  String? verifyCode(String code) {
    if (_pendingEmail == null) return 'Enter your email to request a code.';
    if (codeExpired) return 'This code has expired. Request another code.';
    if (!RegExp(r'^\d{6}$').hasMatch(code.trim())) {
      return 'Enter the 6-digit code.';
    }
    if (code.trim() != demoCode) return 'Incorrect code. Please try again.';
    _profile = TouristProfile(email: _pendingEmail!);
    _pendingEmail = null;
    _issuedAt = null;
    notifyListeners();
    return null;
  }

  String? updateProfile({required String name, required String phone}) {
    if (_profile == null) return 'Sign in to update your profile.';
    final error =
        TouristProfile.validateName(name) ??
        TouristProfile.validatePhone(phone);
    if (error != null) return error;
    _profile = TouristProfile(
      email: _profile!.email,
      name: name.trim(),
      phone: phone.trim(),
    );
    notifyListeners();
    return null;
  }

  void signOut() {
    _profile = null;
    _pendingEmail = null;
    _issuedAt = null;
    notifyListeners();
  }
}

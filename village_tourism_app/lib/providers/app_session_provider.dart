import 'package:flutter/foundation.dart';

import '../models/villager_application.dart';

import 'tourist_session_provider.dart';
import 'villager_onboarding_provider.dart';

enum AppRole { guest, tourist, villager }

class AppSessionProvider extends ChangeNotifier {
  AppSessionProvider(this.tourist, this.villager) {
    tourist.addListener(_synchronize);
    villager.addListener(_synchronize);
    _synchronize();
  }

  final TouristSessionProvider tourist;
  final VillagerOnboardingProvider villager;
  AppRole _role = AppRole.guest;
  VillagerApprovalStatus? _approvalStatus;
  bool _synchronizing = false;
  AppRole get role => _role;
  bool get isVillager => _role == AppRole.villager;
  bool get isTourist => _role == AppRole.tourist;

  void _synchronize() {
    if (_synchronizing) return;
    final previousRole = _role;
    final previousApprovalStatus = _approvalStatus;
    _synchronizing = true;
    try {
      // Keep the active role until sign-out, including when another OTP is requested.
      final keepTouristSession = _role == AppRole.tourist && tourist.isSignedIn;
      if (villager.hasVerifiedPhone && !keepTouristSession) {
        _role = AppRole.villager;
        if (tourist.isSignedIn || tourist.pendingEmail != null) {
          tourist.signOut();
        }
      } else if (tourist.isSignedIn) {
        _role = AppRole.tourist;
        if (villager.hasVerifiedPhone || villager.hasPendingVerification) {
          villager.signOut();
        }
      } else {
        _role = AppRole.guest;
      }
    } finally {
      _synchronizing = false;
    }
    _approvalStatus = villager.application?.status;
    // Profile edits should not rebuild the route stack while a form is saving.
    if (_role != previousRole || _approvalStatus != previousApprovalStatus) {
      notifyListeners();
    }
  }

  void signOut() {
    _synchronizing = true;
    tourist.signOut();
    villager.signOut();
    _role = AppRole.guest;
    _approvalStatus = null;
    _synchronizing = false;
    notifyListeners();
  }

  @override
  void dispose() {
    tourist.removeListener(_synchronize);
    villager.removeListener(_synchronize);
    super.dispose();
  }
}

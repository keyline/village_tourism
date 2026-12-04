import 'package:flutter/foundation.dart';

import 'villager_application.dart';

@immutable
class VillagerOtpChallenge {
  const VillagerOtpChallenge({
    required this.id,
    required this.expiresIn,
    required this.resendAfter,
    this.localCode,
  });

  factory VillagerOtpChallenge.fromJson(Map<String, dynamic> json) =>
      VillagerOtpChallenge(
        id: json['challenge_id'] as String,
        expiresIn: Duration(seconds: json['expires_in'] as int),
        resendAfter: Duration(seconds: json['resend_after'] as int),
        localCode: json['local_code'] as String?,
      );

  final String id;
  final Duration expiresIn;
  final Duration resendAfter;
  final String? localCode;
}

@immutable
class VillagerSession {
  const VillagerSession({required this.phone, this.application});

  factory VillagerSession.fromJson(Map<String, dynamic> json) =>
      VillagerSession(
        phone: json['phone'] as String,
        application: json['application'] == null
            ? null
            : VillagerApplication.fromJson(
                json['application'] as Map<String, dynamic>,
              ),
      );

  final String phone;
  final VillagerApplication? application;
}

import 'package:flutter/foundation.dart';

import 'villager_registration.dart';
import 'village.dart';
import 'tourism_state.dart';

enum VillagerApprovalStatus {
  approved('Approved'),
  pending('Pending review'),
  rejected('Changes required');

  const VillagerApprovalStatus(this.label);
  final String label;
}

@immutable
class VillagerApplication {
  const VillagerApplication({
    required this.registration,
    required this.submittedAt,
    this.status = VillagerApprovalStatus.pending,
    this.rejectionReason = '',
    this.submissionVersion = 1,
  });

  factory VillagerApplication.fromJson(Map<String, dynamic> json) {
    final village = json['village'] as Map<String, dynamic>;
    final stateName = village['state'] as String;
    final state = TourismState.fromJson({
      'id': stateName.toLowerCase().replaceAll(' ', '-'),
      'name': stateName,
    });
    return VillagerApplication(
      registration: VillagerRegistration(
        name: json['name'] as String,
        address: json['address'] as String? ?? '',
        phone: json['phone'] as String,
        village: Village.fromJson(village, state: state),
      ),
      submittedAt: DateTime.parse(json['submitted_at'] as String),
      status: VillagerApprovalStatus.values.byName(json['status'] as String),
      rejectionReason: json['rejection_reason'] as String? ?? '',
      submissionVersion: json['submission_version'] as int,
    );
  }

  final int submissionVersion;
  final VillagerRegistration registration;
  final DateTime submittedAt;
  final VillagerApprovalStatus status;
  final String rejectionReason;
}

import 'package:flutter/foundation.dart';

import 'villager_registration.dart';
import 'village.dart';
import 'tourism_state.dart';
import 'tourism_district.dart';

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
    final village = json['village'] as Map<String, dynamic>?;
    final stateData = json['state'] as Map<String, dynamic>?;
    final stateName = village?['state'] as String?;
    final state = stateData != null
        ? TourismState.fromJson(stateData)
        : stateName != null
        ? TourismState.fromJson({
            'id': stateName.toLowerCase().replaceAll(' ', '-'),
            'name': stateName,
            'state_id': village?['state_id'],
          })
        : null;
    final districtData = json['district'] as Map<String, dynamic>?;
    final fullName = (json['name'] as String).trim();
    var split = fullName.indexOf(' ');
    if (split >= 0 && fullName.length - split - 1 > 40) {
      split = fullName.lastIndexOf(' ', 40);
    }
    final primary = village == null
        ? null
        : Village.fromJson(village, state: state!);
    final additional = (json['villages'] as List? ?? const [])
        .map((row) {
          final data = row as Map<String, dynamic>;
          final stateName = data['state'] as String;
          return Village.fromJson(
            data,
            state: TourismState.fromJson({
              'id': stateName.toLowerCase().replaceAll(' ', '-'),
              'name': stateName,
              'state_id': data['state_id'],
            }),
          );
        })
        .where((item) => item.id != primary?.id)
        .toList();
    return VillagerApplication(
      registration: VillagerRegistration(
        firstName: split < 0 ? fullName : fullName.substring(0, split),
        lastName: split < 0 ? '' : fullName.substring(split + 1),
        address: json['address'] as String? ?? '',
        phone: json['phone'] as String,
        village: primary,
        state: state,
        district: districtData == null
            ? null
            : TourismDistrict.fromJson(districtData),
        email: json['email'] as String? ?? '',
        additionalVillages: List.unmodifiable(additional),
        villagerType: json['villager_type'] as String? ?? '',
        guideType: json['guide_type'] as String? ?? '',
        otherType: json['other_type'] as String? ?? '',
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

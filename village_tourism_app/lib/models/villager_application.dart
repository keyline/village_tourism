import 'package:flutter/foundation.dart';

import 'villager_registration.dart';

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
  });

  final VillagerRegistration registration;
  final DateTime submittedAt;
  final VillagerApprovalStatus status;
  final String rejectionReason;
}

import 'package:flutter/material.dart';

import '../../../models/tourist_activity.dart';
import '../../../theme/app_theme.dart';

class ActivityStatusBadge extends StatelessWidget {
  const ActivityStatusBadge({required this.status, super.key});
  final ActivityStatus status;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
    decoration: BoxDecoration(
      color: status == ActivityStatus.pending
          ? const Color(0xFFF5E9D8)
          : JharkhandColors.highlight,
      borderRadius: BorderRadius.circular(6),
    ),
    child: Text(
      status.label,
      style: Theme.of(context).textTheme.labelSmall?.copyWith(
        color: status == ActivityStatus.pending
            ? AppColors.terracotta
            : JharkhandColors.primary,
      ),
    ),
  );
}

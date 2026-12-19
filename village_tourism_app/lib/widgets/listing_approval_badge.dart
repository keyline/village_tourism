import 'package:flutter/material.dart';

import '../models/villager_listing.dart';
import '../theme/app_theme.dart';

class ListingApprovalBadge extends StatelessWidget {
  const ListingApprovalBadge({required this.status, super.key});
  final ListingApprovalStatus status;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
    decoration: BoxDecoration(
      color: JharkhandColors.highlight,
      borderRadius: BorderRadius.circular(6),
    ),
    child: Text(
      status.label,
      style: Theme.of(context).textTheme.labelSmall?.copyWith(
        color: status == ListingApprovalStatus.rejected
            ? AppColors.terracotta
            : JharkhandColors.primary,
      ),
    ),
  );
}

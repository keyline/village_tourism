import 'package:flutter/material.dart';

import '../../models/villager_content.dart';
import '../../theme/app_theme.dart';

class ContentStatusBadge extends StatelessWidget {
  const ContentStatusBadge({required this.status, super.key});
  final ContentStatus status;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
    decoration: BoxDecoration(
      color: switch (status) {
        ContentStatus.approved => JharkhandColors.highlight,
        ContentStatus.pending => const Color(0xFFFFF1CF),
        ContentStatus.deapproved => const Color(0xFFFBE5DE),
        ContentStatus.deactivated => const Color(0xFFEEEEEB),
      },
      borderRadius: BorderRadius.circular(6),
    ),
    child: Text(status.label, style: Theme.of(context).textTheme.labelSmall),
  );
}

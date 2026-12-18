import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../models/tourist_activity.dart';
import '../../../theme/app_theme.dart';

class HostReplyCard extends StatelessWidget {
  const HostReplyCard({required this.activity, super.key});
  final TouristActivity activity;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.forTheme(context, AppColors.line)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Host reply', style: text.titleSmall),
          const SizedBox(height: 3),
          Text(activity.listing.host, style: text.labelMedium),
          if (activity.repliedAt != null)
            Text(
              DateFormat('d MMM yyyy · h:mm a').format(activity.repliedAt!),
              style: text.bodySmall,
            ),
          const SizedBox(height: 8),
          SelectableText(activity.hostReply.trim(), style: text.bodyMedium),
        ],
      ),
    );
  }
}

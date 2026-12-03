import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../models/tourist_activity.dart';
import '../../activity/widgets/activity_status_badge.dart';
import 'host_reply_card.dart';

class ActivityRecordDetails extends StatelessWidget {
  const ActivityRecordDetails({required this.activity, super.key});
  final TouristActivity activity;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 6,
          children: [
            ActivityStatusBadge(status: activity.status),
            if (activity.isSample)
              Text('Sample activity', style: text.bodySmall),
          ],
        ),
        const SizedBox(height: 8),
        Text(activity.status.description, style: text.bodySmall),
        const SizedBox(height: 12),
        Text('Reference · ${activity.id}', style: text.labelLarge),
        Text(
          DateFormat('d MMM yyyy · h:mm a').format(activity.createdAt),
          style: text.bodySmall,
        ),
        const Divider(height: 24),
        Text('Your details', style: text.titleSmall),
        const SizedBox(height: 6),
        Text(activity.name, style: text.bodyMedium),
        SelectableText(activity.email, style: text.bodyMedium),
        if (activity.phone.isNotEmpty)
          Text(activity.phone, style: text.bodyMedium),
        if (!activity.isEvent) ...[
          const SizedBox(height: 16),
          Text('Your enquiry', style: text.titleSmall),
          const SizedBox(height: 6),
          Text(activity.message, style: text.bodyMedium),
          if (activity.hasReply) ...[
            const SizedBox(height: 12),
            HostReplyCard(activity: activity),
          ],
        ],
        const SizedBox(height: 16),
        Text(
          'No payment has been collected. Arrange any payment directly with the host.',
          style: text.bodySmall,
        ),
      ],
    );
  }
}

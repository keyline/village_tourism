import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../models/villager_application.dart';
import '../../../theme/app_theme.dart';

class VillagerApplicationSummary extends StatelessWidget {
  const VillagerApplicationSummary({required this.application, super.key});
  final VillagerApplication application;

  @override
  Widget build(BuildContext context) {
    final details = application.registration;
    final text = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(details.name, style: text.titleSmall),
          const SizedBox(height: 4),
          for (final village in details.villages)
            Text(
              '${village.name}, ${village.state.label}',
              style: text.bodySmall,
            ),
          if (details.villagerType.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(details.villagerType, style: text.bodySmall),
            if (details.guideType.isNotEmpty)
              Text(details.guideType, style: text.bodySmall),
            if (details.otherType.isNotEmpty)
              Text(details.otherType, style: text.bodySmall),
          ],
          const Divider(height: 22),
          Text('Verified mobile number', style: text.labelSmall),
          const SizedBox(height: 3),
          SelectableText(details.formattedPhone, style: text.bodyMedium),
          if (details.address.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text('Address', style: text.labelSmall),
            const SizedBox(height: 3),
            Text(details.address, style: text.bodyMedium),
          ],
          const SizedBox(height: 12),
          Text(
            'Submitted ${DateFormat('d MMM yyyy · h:mm a').format(application.submittedAt)}',
            style: text.bodySmall,
          ),
        ],
      ),
    );
  }
}

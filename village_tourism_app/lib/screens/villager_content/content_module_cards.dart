import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/villager_content.dart';
import '../../providers/villager_content_provider.dart';
import '../../widgets/account_option_card.dart';

class ContentModuleCards extends StatelessWidget {
  const ContentModuleCards({required this.onSelected, super.key});
  final ValueChanged<ContentSection> onSelected;

  static IconData icon(String module) => switch (module) {
    'tours' => Icons.route_outlined,
    'attractions' => Icons.landscape_outlined,
    'events' => Icons.event_outlined,
    'accommodations' => Icons.cottage_outlined,
    'offerings' => Icons.handyman_outlined,
    'local-businesses' => Icons.storefront_outlined,
    _ => Icons.category_outlined,
  };

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<VillagerContentProvider>();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (provider.loading && provider.modules.isEmpty)
          const LinearProgressIndicator(minHeight: 2),
        if (provider.error != null) ...[
          Text(provider.error!, style: Theme.of(context).textTheme.bodySmall),
          TextButton(
            onPressed: provider.loading ? null : provider.loadModules,
            child: const Text('Retry listing options'),
          ),
        ],
        for (final module in provider.modules)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: AccountOptionCard(
              title: module.label,
              description:
                  module.counts.values.fold<int>(
                        0,
                        (sum, value) => sum + value,
                      ) ==
                      0
                  ? 'Create and manage your ${module.label.toLowerCase()}.'
                  : '${module.counts['pending'] ?? 0} awaiting review, ${module.counts['approved'] ?? 0} approved',
              icon: icon(module.id),
              onTap: () => onSelected(module),
            ),
          ),
      ],
    );
  }
}

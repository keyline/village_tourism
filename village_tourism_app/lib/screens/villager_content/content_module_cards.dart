import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/villager_content.dart';
import '../../providers/villager_content_provider.dart';
import '../../theme/app_theme.dart';
import '../../theme/listing_icons.dart';

class ContentModuleCards extends StatelessWidget {
  const ContentModuleCards({required this.onSelected, super.key});
  final ValueChanged<ContentSection> onSelected;

  Widget _gridCard(BuildContext context, ContentSection module) {
    final text = Theme.of(context).textTheme;
    return Card(
      margin: EdgeInsets.zero,
      elevation: 0,
      color: Theme.of(context).cardTheme.color,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: AppColors.forTheme(context, AppColors.line)),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => onSelected(module),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                listingModuleIcon(module.id),
                size: 28,
                color: Theme.of(context).colorScheme.primary,
              ),
              const SizedBox(height: 10),
              Text(
                module.label,
                style: text.labelMedium,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                '${module.counts['pending'] ?? 0} awaiting review\n${module.counts['approved'] ?? 0} approved',
                style: text.labelSmall,
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }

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
        for (var row = 0; row < provider.modules.length; row += 3)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 10,
                children: [
                  for (var column = 0; column < 3; column++)
                    Expanded(
                      child: row + column < provider.modules.length
                          ? _gridCard(context, provider.modules[row + column])
                          : const SizedBox.shrink(),
                    ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

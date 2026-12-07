import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../providers/village_directory_provider.dart';
import '../../../widgets/app_dropdown_field.dart';

class VillagerLocationFields extends StatelessWidget {
  const VillagerLocationFields({super.key});

  @override
  Widget build(BuildContext context) {
    final directory = context.watch<VillageDirectoryProvider>();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                'Your location',
                style: Theme.of(context).textTheme.titleSmall,
              ),
            ),
            IconButton(
              tooltip: 'Refresh locations',
              onPressed: directory.isLoading ? null : directory.refresh,
              icon: const Icon(Icons.refresh_rounded, size: 18),
            ),
          ],
        ),
        KeyedSubtree(
          key: const Key('villager-state'),
          child: AppDropdownField<String>(
            key: ValueKey('villager-state-${directory.state?.id}'),
            initialValue: directory.state?.id ?? '',
            label: 'State (optional)',
            options: {
              '': 'Select state',
              for (final state in directory.states) state.id: state.label,
            },
            onChanged: directory.isLoading || directory.states.isEmpty
                ? null
                : (value) => directory.selectState(value ?? ''),
          ),
        ),
        const SizedBox(height: 12),
        KeyedSubtree(
          key: const Key('villager-district'),
          child: AppDropdownField<String>(
            key: ValueKey(
              'villager-district-${directory.state?.id}-${directory.district}',
            ),
            initialValue: directory.district ?? '',
            label: 'District (optional)',
            options: {'': 'Select district', ...directory.districts},
            onChanged:
                directory.isLoading ||
                    directory.state == null ||
                    directory.districts.isEmpty
                ? null
                : directory.selectDistrict,
          ),
        ),
        const SizedBox(height: 12),
        KeyedSubtree(
          key: const Key('villager-village'),
          child: AppDropdownField<String>(
            key: ValueKey(
              'villager-village-${directory.state?.id}-${directory.district}-${directory.village?.id}',
            ),
            initialValue: directory.village?.id ?? '',
            label: 'Village / location (optional)',
            options: {
              '': 'Select village',
              for (final village in directory.villages)
                village.id: village.name,
            },
            onChanged: directory.canSelectVillage && directory.district != null
                ? directory.selectVillage
                : null,
          ),
        ),
        if (directory.isLoading) ...[
          const SizedBox(height: 10),
          const LinearProgressIndicator(
            minHeight: 2,
            semanticsLabel: 'Loading locations',
          ),
        ] else if (directory.error != null) ...[
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(
                child: Text(
                  directory.error!,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
              TextButton(
                onPressed: directory.retry,
                child: const Text('Retry'),
              ),
            ],
          ),
        ] else if (directory.states.isEmpty) ...[
          const SizedBox(height: 8),
          Text(
            'Locations are currently unavailable. You can leave your location blank.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ] else if (directory.district != null &&
            directory.villages.isEmpty) ...[
          const SizedBox(height: 8),
          Text(
            'No active villages in this district. You can leave the village blank.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ],
    );
  }
}

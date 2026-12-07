import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../providers/village_directory_provider.dart';
import '../../../widgets/app_dropdown_field.dart';
import 'villager_village_field.dart';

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
                'Villages / locations',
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
            initialValue: directory.state?.id,
            label: 'State',
            hint: 'Select your state',
            validator: (value) => value == null ? 'Select your state.' : null,
            options: {
              for (final state in directory.states) state.id: state.label,
            },
            onChanged: directory.loadingStates || directory.states.isEmpty
                ? null
                : (value) {
                    if (value != null) directory.selectState(value);
                  },
          ),
        ),
        const SizedBox(height: 12),
        if (directory.districts.isNotEmpty) ...[
          KeyedSubtree(
            key: const Key('villager-district'),
            child: AppDropdownField<String>(
              key: ValueKey(
                'villager-district-${directory.state?.id}-${directory.district}',
              ),
              initialValue: directory.district,
              label: 'District',
              hint: 'Select your district',
              validator: (value) =>
                  value == null ? 'Select your district.' : null,
              options: directory.districts,
              onChanged: directory.isLoading ? null : directory.selectDistrict,
            ),
          ),
          const SizedBox(height: 12),
        ],
        VillagerVillageField(directory: directory),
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
        ] else if (directory.villages.isEmpty) ...[
          const SizedBox(height: 8),
          Text(
            directory.states.isEmpty
                ? 'No villages are available for registration yet. Please check again later.'
                : directory.districts.isNotEmpty && directory.district == null
                ? 'Select a district to see its villages.'
                : 'No active villages in this state. Refresh or choose another state.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ],
    );
  }
}

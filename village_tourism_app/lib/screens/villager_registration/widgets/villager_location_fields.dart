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
            Text('Your village', style: Theme.of(context).textTheme.titleSmall),
            IconButton(
              tooltip: 'Refresh locations',
              onPressed: directory.isLoading ? null : directory.refresh,
              icon: const Icon(Icons.refresh_rounded, size: 18),
            ),
          ],
        ),
        AppDropdownField<String>(
          key: const Key('villager-state'),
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
        const SizedBox(height: 12),
        AppDropdownField<String>(
          key: ValueKey('villager-village-${directory.state?.id}'),
          initialValue: directory.village?.id,
          label: 'Village',
          hint: 'Select your village',
          validator: (value) => value == null ? 'Select your village.' : null,
          options: {
            for (final village in directory.villages) village.id: village.name,
          },
          onChanged: directory.canSelectVillage
              ? directory.selectVillage
              : null,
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
        ] else if (directory.villages.isEmpty) ...[
          const SizedBox(height: 8),
          Text(
            directory.states.isEmpty
                ? 'No villages are available for registration yet. Please check again later.'
                : 'No active villages in this state. Refresh or choose another state.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ],
    );
  }
}

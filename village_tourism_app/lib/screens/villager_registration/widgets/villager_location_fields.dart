import 'package:flutter/material.dart';

import '../../../data/demo_locations.dart';
import '../../../models/village.dart';

class VillagerLocationFields extends StatelessWidget {
  const VillagerLocationFields({
    required this.stateId,
    required this.village,
    required this.onStateChanged,
    required this.onVillageChanged,
    super.key,
  });
  final String stateId;
  final Village? village;
  final ValueChanged<String> onStateChanged;
  final ValueChanged<Village?> onVillageChanged;

  @override
  Widget build(BuildContext context) {
    final villages = villagesForState(stateId);
    final style = Theme.of(context).textTheme.bodyMedium;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DropdownButtonFormField<String>(
          key: const Key('villager-state'),
          initialValue: stateId,
          isExpanded: true,
          style: style,
          decoration: const InputDecoration(labelText: 'State'),
          items: [
            for (final state in tourismStates)
              DropdownMenuItem(value: state.id, child: Text(state.label)),
          ],
          onChanged: (value) {
            if (value != null) onStateChanged(value);
          },
        ),
        const SizedBox(height: 12),
        DropdownButtonFormField<String>(
          key: ValueKey('villager-village-$stateId'),
          initialValue: village?.id,
          isExpanded: true,
          style: style,
          decoration: const InputDecoration(
            labelText: 'Village',
            errorMaxLines: 3,
          ),
          hint: const Text('Select your village'),
          validator: (value) => value == null ? 'Select your village.' : null,
          items: [
            for (final village in villages)
              DropdownMenuItem(value: village.id, child: Text(village.name)),
          ],
          onChanged: (value) => onVillageChanged(
            villages.where((item) => item.id == value).firstOrNull,
          ),
        ),
      ],
    );
  }
}

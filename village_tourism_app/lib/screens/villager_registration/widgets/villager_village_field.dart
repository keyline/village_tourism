import 'package:flutter/material.dart';

import '../../../models/village.dart';
import '../../../providers/village_directory_provider.dart';
import '../../../widgets/app_selection_sheet.dart';
import 'villager_village_picker.dart';

class VillagerVillageField extends StatelessWidget {
  const VillagerVillageField({required this.directory, super.key});
  final VillageDirectoryProvider directory;

  Future<void> _select(
    BuildContext context,
    VillageDirectoryProvider directory,
  ) async {
    final stateId = directory.state?.id;
    final districtId = directory.district;
    final villages = List<Village>.of(directory.villages);
    final selection = await showAppSelectionSheet<Set<String>>(
      context: context,
      builder: (_) => VillagerVillagePicker(
        villages: villages,
        selectedIds: directory.selectedVillages
            .map((village) => village.id)
            .toSet(),
      ),
    );
    if (selection == null ||
        !context.mounted ||
        !directory.canSelectVillage ||
        directory.state?.id != stateId ||
        directory.district != districtId) {
      return;
    }
    for (final village in villages) {
      if (!selection.contains(village.id)) {
        directory.setVillageSelected(village.id, false);
      }
    }
    for (final id in selection) {
      if (villages.any((village) => village.id == id)) {
        directory.setVillageSelected(id, true);
      }
    }
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      KeyedSubtree(
        key: ValueKey('villager-village-${directory.state?.id}'),
        child: FormField<List<Village>>(
          key: ValueKey(
            directory.selectedVillages.map((village) => village.id).join(','),
          ),
          validator: (_) => directory.selectedVillages.isEmpty
              ? 'Select at least one village.'
              : null,
          builder: (field) => InkWell(
            onTap: directory.canSelectVillage
                ? () => _select(context, directory)
                : null,
            borderRadius: BorderRadius.circular(12),
            child: InputDecorator(
              decoration: InputDecoration(
                labelText: 'Villages / locations',
                errorText: field.errorText,
                errorMaxLines: 3,
                enabled: directory.canSelectVillage,
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 12,
                ),
                constraints: const BoxConstraints(minHeight: 48),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      directory.selectedVillages.isEmpty
                          ? 'Select villages'
                          : '${directory.selectedVillages.length} selected',
                      style: Theme.of(context).textTheme.bodyMedium
                          ?.copyWith(fontSize: 13, height: 1.3),
                    ),
                  ),
                  const Icon(Icons.keyboard_arrow_down_rounded, size: 18),
                ],
              ),
            ),
          ),
        ),
      ),
      if (directory.selectedVillages.isNotEmpty) ...[
        const SizedBox(height: 8),
        Wrap(
          spacing: 6,
          runSpacing: 4,
          children: [
            for (final village in directory.selectedVillages)
              InputChip(
                label: Text(
                  '${village.name}, ${village.state.label}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                onDeleted: () =>
                    directory.setVillageSelected(village.id, false),
                deleteIcon: const Icon(Icons.close_rounded, size: 15),
                tooltip: 'Remove ${village.name}',
              ),
          ],
        ),
        Text(
          'The first selected location is your primary village.',
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ],
    ],
  );
}

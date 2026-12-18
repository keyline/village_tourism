import 'package:flutter/material.dart';

import '../../providers/village_directory_provider.dart';
import '../../widgets/app_dropdown_field.dart';
import 'content_multi_select_field.dart';

class ContentLocationFields extends StatelessWidget {
  const ContentLocationFields({
    required this.directory,
    required this.villageRequired,
    required this.onChanged,
    required this.onParentChanged,
    this.showState = true,
    this.talukaField,
    super.key,
  });
  final VillageDirectoryProvider directory;
  final bool villageRequired;
  final VoidCallback onChanged;
  final VoidCallback onParentChanged;
  final bool showState;
  final Widget? talukaField;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      if (showState) ...[
        AppDropdownField<String>(
          key: ValueKey('content-state-${directory.state?.id}'),
          label: 'State',
          initialValue: directory.state?.id ?? '',
          options: {
            '': 'Select state',
            for (final state in directory.states) state.id: state.label,
          },
          validator: (value) =>
              value == null || value.isEmpty ? 'Choose a state.' : null,
          onChanged: directory.isLoading || directory.states.isEmpty
              ? null
              : (value) async {
                  onParentChanged();
                  await directory.selectState(value ?? '');
                },
        ),
        const SizedBox(height: 12),
      ],
      AppDropdownField<String>(
        key: ValueKey(
          'content-district-${directory.state?.id}-${directory.district}',
        ),
        label: 'District',
        initialValue: directory.district ?? '',
        options: {'': 'Select district', ...directory.districts},
        validator: (value) =>
            value == null || value.isEmpty ? 'Choose a district.' : null,
        onChanged:
            directory.isLoading ||
                directory.state == null ||
                directory.districts.isEmpty
            ? null
            : (value) {
                directory.selectDistrict(value);
                onParentChanged();
              },
      ),
      const SizedBox(height: 12),
      ?talukaField,
      ContentMultiSelectField(
        key: const Key('content-villages'),
        label: 'Locations / villages',
        required: villageRequired,
        options: {
          for (final village in directory.villages) village.id: village.name,
        },
        selected: directory.selectedVillages.map((item) => item.id).toSet(),
        onChanged: directory.isLoading || directory.district == null
            ? null
            : (values) {
                final existing = directory.selectedVillages
                    .map((item) => item.id)
                    .toSet();
                for (final id in existing.difference(values)) {
                  directory.setVillageSelected(id, false);
                }
                for (final id in values) {
                  directory.setVillageSelected(id, true);
                }
                onChanged();
              },
      ),
      if (directory.isLoading)
        const Padding(
          padding: EdgeInsets.only(top: 8),
          child: LinearProgressIndicator(minHeight: 2),
        ),
      if (directory.error != null)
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
              child: const Text('Retry locations'),
            ),
          ],
        ),
      const SizedBox(height: 12),
    ],
  );
}

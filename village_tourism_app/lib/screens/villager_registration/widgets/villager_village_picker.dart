import 'package:flutter/material.dart';

import '../../../models/village.dart';
import '../../../widgets/app_selection_sheet.dart';

class VillagerVillagePicker extends StatefulWidget {
  const VillagerVillagePicker({
    required this.villages,
    required this.selectedIds,
    super.key,
  });
  final List<Village> villages;
  final Set<String> selectedIds;

  @override
  State<VillagerVillagePicker> createState() => _VillagerVillagePickerState();
}

class _VillagerVillagePickerState extends State<VillagerVillagePicker> {
  late final _selected = Set<String>.of(widget.selectedIds);
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final villages = widget.villages
        .where((village) => village.name.toLowerCase().contains(_query))
        .toList();
    return AppSelectionSheet(
      title: 'Select villages / locations',
      searchField: TextField(
        key: const Key('villager-village-search'),
        style: Theme.of(context).textTheme.bodyMedium
            ?.copyWith(fontSize: 13, height: 1.3),
        decoration: const InputDecoration(
          hintText: 'Search villages',
          prefixIcon: Icon(Icons.search_rounded, size: 18),
        ),
        onChanged: (value) =>
            setState(() => _query = value.trim().toLowerCase()),
      ),
      sliver: villages.isEmpty
          ? const SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.all(16),
                child: Text('No matching villages.'),
              ),
            )
          : SliverList.builder(
              itemCount: villages.length,
              itemBuilder: (_, index) {
                final village = villages[index];
                return CheckboxListTile(
                  key: ValueKey('select-village-${village.id}'),
                  controlAffinity: ListTileControlAffinity.leading,
                  title: Text(village.name),
                  value: _selected.contains(village.id),
                  onChanged: (selected) => setState(() {
                    if (selected == true) {
                      _selected.add(village.id);
                    } else {
                      _selected.remove(village.id);
                    }
                  }),
                );
              },
            ),
      footer: FilledButton(
        key: const Key('confirm-villager-villages'),
        onPressed: () => Navigator.pop(context, _selected),
        child: const Text('Done'),
      ),
    );
  }
}

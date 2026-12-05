import 'package:flutter/material.dart';

import '../../../models/village.dart';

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
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.sizeOf(context).height * .7,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Select villages / locations',
                        style: Theme.of(context).textTheme.titleSmall,
                      ),
                    ),
                    IconButton(
                      tooltip: 'Close selection',
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.close_rounded, size: 18),
                    ),
                  ],
                ),
                TextField(
                  key: const Key('villager-village-search'),
                  style: Theme.of(context).textTheme.bodyMedium,
                  decoration: const InputDecoration(
                    hintText: 'Search villages',
                    prefixIcon: Icon(Icons.search_rounded, size: 18),
                  ),
                  onChanged: (value) =>
                      setState(() => _query = value.trim().toLowerCase()),
                ),
                const SizedBox(height: 8),
                Flexible(
                  child: villages.isEmpty
                      ? const Padding(
                          padding: EdgeInsets.all(16),
                          child: Text('No matching villages.'),
                        )
                      : ListView.builder(
                          shrinkWrap: true,
                          itemCount: villages.length,
                          itemBuilder: (_, index) {
                            final village = villages[index];
                            return CheckboxListTile(
                              key: ValueKey('select-village-${village.id}'),
                              contentPadding: EdgeInsets.zero,
                              dense: true,
                              controlAffinity: ListTileControlAffinity.leading,
                              title: Text(
                                village.name,
                                style: Theme.of(context).textTheme.bodyMedium,
                              ),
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
                ),
                const SizedBox(height: 8),
                FilledButton(
                  key: const Key('confirm-villager-villages'),
                  onPressed: () => Navigator.pop(context, _selected),
                  child: const Text('Done'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

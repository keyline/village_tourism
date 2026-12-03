import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../data/demo_locations.dart';
import '../providers/location_provider.dart';
import 'location_picker.dart';

Future<void> chooseTourismState(BuildContext context) async {
  final location = context.read<LocationProvider>();
  final selection = await _showPicker(
    context,
    LocationPicker(
      title: 'Choose state',
      searchHint: 'Search states',
      options: {for (final state in tourismStates) state.id: state.label},
      selectedId: location.state.id,
      icon: Icons.public,
    ),
  );
  if (!context.mounted || selection == null) return;
  location.selectState(selection);
}

Future<void> chooseTourismVillage(BuildContext context) async {
  final location = context.read<LocationProvider>();
  final stateId = location.state.id;
  final selection = await _showPicker(
    context,
    LocationPicker(
      title: 'Villages in ${location.state.label}',
      searchHint: 'Search villages',
      options: {
        '': 'All villages',
        for (final village in villagesForState(stateId))
          village.id: village.name,
      },
      selectedId: location.village?.id ?? '',
      icon: Icons.cottage_outlined,
    ),
  );
  if (!context.mounted || selection == null || stateId != location.state.id) {
    return;
  }
  location.selectVillage(selection.isEmpty ? null : selection);
}

Future<String?> _showPicker(BuildContext context, LocationPicker picker) {
  FocusManager.instance.primaryFocus?.unfocus();
  return showModalBottomSheet<String>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    useSafeArea: true,
    constraints: const BoxConstraints(maxWidth: 600),
    builder: (context) => picker,
  );
}

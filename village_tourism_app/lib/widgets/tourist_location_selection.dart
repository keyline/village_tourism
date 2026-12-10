import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/tourist_catalog_provider.dart';
import 'location_picker.dart';

Future<void> chooseTouristCatalogLocation(
  BuildContext context,
  String kind,
) async {
  final catalog = context.read<TouristCatalogProvider>();
  final directory = catalog.directory;
  final stateId = directory.state?.id;
  final districtId = directory.district;
  final options = switch (kind) {
    'state' => {
      '': 'All states',
      for (final state in directory.states) state.id: state.label,
    },
    'district' => {'': 'All districts', ...directory.districts},
    _ => {
      '': 'All villages',
      for (final village in directory.villages) village.id: village.name,
    },
  };
  final selected = switch (kind) {
    'state' => stateId,
    'district' => districtId,
    _ => directory.village?.id,
  };
  final title = switch (kind) {
    'state' => 'Choose state',
    'district' => 'Choose district',
    _ => 'Choose village',
  };
  FocusManager.instance.primaryFocus?.unfocus();
  final result = await showModalBottomSheet<String>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    useSafeArea: true,
    constraints: const BoxConstraints(maxWidth: 600),
    builder: (_) => LocationPicker(
      title: title,
      searchHint: 'Search locations',
      options: options,
      selectedId: selected ?? '',
      icon: Icons.place_outlined,
    ),
  );
  if (!context.mounted || result == null) return;
  if (kind != 'state' && directory.state?.id != stateId) return;
  if (kind == 'village' && directory.district != districtId) return;
  switch (kind) {
    case 'state':
      await catalog.selectState(result);
    case 'district':
      await catalog.selectDistrict(result.isEmpty ? null : result);
    default:
      await catalog.selectVillage(result.isEmpty ? null : result);
  }
}

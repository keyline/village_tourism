import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../providers/location_provider.dart';
import '../../../models/listing.dart';
import '../../../widgets/experience_search_field.dart';
import '../../../widgets/listing_sort_button.dart';
import '../../../widgets/listing_type_filter.dart';
import '../../../widgets/location_bar.dart';
import '../../../widgets/location_selection.dart';

class SearchHeader extends StatelessWidget {
  const SearchHeader({
    required this.controller,
    required this.selectedType,
    required this.category,
    required this.nearestFirst,
    required this.onQueryChanged,
    required this.onTypeChanged,
    required this.onChooseCategory,
    required this.onClearCategory,
    required this.onToggleSort,
    super.key,
  });

  final TextEditingController controller;
  final ListingType? selectedType;
  final String? category;
  final bool nearestFirst;
  final ValueChanged<String> onQueryChanged;
  final ValueChanged<ListingType?> onTypeChanged;
  final VoidCallback onChooseCategory;
  final VoidCallback onClearCategory;
  final VoidCallback onToggleSort;

  @override
  Widget build(BuildContext context) {
    final location = context.watch<LocationProvider>();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        LocationBar(
          state: location.state,
          village: location.village,
          onChooseState: () => chooseTourismState(context),
          onChooseVillage: () => chooseTourismVillage(context),
        ),
        const SizedBox(height: 12),
        ExperienceSearchField(
          controller: controller,
          hintText: 'Search ${location.state.label} experiences…',
          onChanged: onQueryChanged,
        ),
        const SizedBox(height: 12),
        ListingTypeFilter(selectedType: selectedType, onChanged: onTypeChanged),
        Wrap(
          spacing: 20,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            TextButton.icon(
              onPressed: onChooseCategory,
              icon: const Icon(Icons.tune_rounded, size: 16),
              label: const Text('Category'),
              style: TextButton.styleFrom(
                padding: EdgeInsets.zero,
                minimumSize: const Size(48, 48),
              ),
            ),
            ListingSortButton(
              nearestFirst: nearestFirst,
              onToggleSort: onToggleSort,
            ),
          ],
        ),
        if (category != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: InputChip(
              label: Text(
                category!,
                style: Theme.of(context).textTheme.labelMedium,
              ),
              onDeleted: onClearCategory,
              deleteButtonTooltipMessage: 'Clear category',
            ),
          ),
      ],
    );
  }
}

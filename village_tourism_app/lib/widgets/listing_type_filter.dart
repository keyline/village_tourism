import 'package:flutter/material.dart';

import '../models/listing.dart';
import 'listing_type_chip.dart';

class ListingTypeFilter extends StatelessWidget {
  const ListingTypeFilter({
    required this.selectedType,
    required this.onChanged,
    super.key,
  });

  final ListingType? selectedType;
  final ValueChanged<ListingType?> onChanged;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        spacing: 8,
        children: [
          ListingTypeChip(
            label: 'All',
            icon: Icons.grid_view_rounded,
            selected: selectedType == null,
            onTap: () => onChanged(null),
          ),
          for (final type in ListingType.values)
            ListingTypeChip(
              label: type.label,
              icon: type.icon,
              selected: selectedType == type,
              onTap: () => onChanged(type),
            ),
        ],
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../data/listing_editor_options.dart';
import '../../../models/listing.dart';
import '../../../models/villager_listing.dart';

class ListingPriceFields extends StatelessWidget {
  const ListingPriceFields({
    required this.price,
    required this.unit,
    required this.type,
    required this.onUnitChanged,
    super.key,
  });
  final TextEditingController price;
  final String unit;
  final ListingType type;
  final ValueChanged<String> onUnitChanged;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      TextFormField(
        style: Theme.of(context).textTheme.bodyMedium,
        key: const Key('listing-price'),
        controller: price,
        keyboardType: TextInputType.number,
        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
        validator: VillagerListing.validatePrice,
        decoration: const InputDecoration(
          labelText: 'Price / fee (₹)',
          helperText: 'Enter 0 if free. Payments are arranged offline.',
          helperMaxLines: 3,
          errorMaxLines: 3,
        ),
      ),
      const SizedBox(height: 12),
      DropdownButtonFormField<String>(
        style: Theme.of(context).textTheme.bodyMedium,
        key: ValueKey('listing-unit-${type.name}'),
        initialValue: unit,
        isExpanded: true,
        decoration: const InputDecoration(labelText: 'Price per'),
        items: [
          for (final value in listingPriceUnits[type]!)
            DropdownMenuItem(value: value, child: Text(value)),
        ],
        onChanged: (value) {
          if (value != null) onUnitChanged(value);
        },
      ),
    ],
  );
}

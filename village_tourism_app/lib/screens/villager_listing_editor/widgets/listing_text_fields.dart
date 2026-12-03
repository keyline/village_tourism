import 'package:flutter/material.dart';

import '../../../models/listing.dart';
import '../../../models/villager_listing.dart';
import '../../../data/listing_editor_options.dart';

class ListingTextFields extends StatelessWidget {
  const ListingTextFields({
    required this.title,
    required this.description,
    required this.type,
    required this.category,
    required this.onTypeChanged,
    required this.onCategoryChanged,
    required this.isEditing,
    super.key,
  });
  final TextEditingController title;
  final TextEditingController description;
  final ListingType type;
  final String? category;
  final ValueChanged<ListingType> onTypeChanged;
  final ValueChanged<String> onCategoryChanged;
  final bool isEditing;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      DropdownButtonFormField<ListingType>(
        style: Theme.of(context).textTheme.bodyMedium,
        key: const Key('listing-type'),
        initialValue: type,
        isExpanded: true,
        decoration: const InputDecoration(labelText: 'Listing type'),
        items: [
          for (final item in ListingType.values)
            DropdownMenuItem(value: item, child: Text(item.label)),
        ],
        onChanged: isEditing
            ? null
            : (value) {
                if (value != null) onTypeChanged(value);
              },
      ),
      const SizedBox(height: 12),
      DropdownButtonFormField<String>(
        style: Theme.of(context).textTheme.bodyMedium,
        key: ValueKey('listing-category-${type.name}'),
        initialValue: category,
        isExpanded: true,
        decoration: const InputDecoration(
          labelText: 'Category',
          errorMaxLines: 3,
        ),
        items: [
          for (final item in listingCategoryOptions[type]!)
            DropdownMenuItem(value: item, child: Text(item)),
        ],
        validator: (value) => value == null ? 'Select a category.' : null,
        onChanged: (value) {
          if (value != null) onCategoryChanged(value);
        },
      ),
      const SizedBox(height: 12),
      TextFormField(
        style: Theme.of(context).textTheme.bodyMedium,
        key: const Key('listing-title'),
        controller: title,
        maxLength: 80,
        textCapitalization: TextCapitalization.sentences,
        textInputAction: TextInputAction.next,
        decoration: const InputDecoration(labelText: 'Title', errorMaxLines: 3),
        validator: VillagerListing.validateTitle,
      ),
      const SizedBox(height: 8),
      TextFormField(
        style: Theme.of(context).textTheme.bodyMedium,
        key: const Key('listing-description'),
        controller: description,
        minLines: 3,
        maxLines: 6,
        maxLength: 2000,
        textCapitalization: TextCapitalization.sentences,
        decoration: const InputDecoration(
          labelText: 'Description',
          alignLabelWithHint: true,
          errorMaxLines: 3,
        ),
        validator: VillagerListing.validateDescription,
      ),
    ],
  );
}

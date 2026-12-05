import 'package:flutter/material.dart';

import '../../../models/listing.dart';
import '../../../widgets/app_dropdown_field.dart';
import '../../../models/villager_listing.dart';
import '../../../models/listing_category.dart';

class ListingTextFields extends StatelessWidget {
  const ListingTextFields({
    required this.title,
    required this.description,
    required this.type,
    required this.category,
    required this.onTypeChanged,
    required this.onCategoryChanged,
    required this.isEditing,
    required this.categories,
    super.key,
  });
  final TextEditingController title;
  final TextEditingController description;
  final ListingType type;
  final String? category;
  final ValueChanged<ListingType> onTypeChanged;
  final ValueChanged<String> onCategoryChanged;
  final bool isEditing;
  final List<ListingCategory> categories;

  @override
  Widget build(BuildContext context) {
    final available = categories
        .where((item) => item.supportsType(type))
        .toList();
    final selected = available.any((item) => '${item.id}' == category)
        ? category
        : null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppDropdownField<ListingType>(
          key: const Key('listing-type'),
          initialValue: type,
          label: 'Listing type',
          options: {for (final item in ListingType.values) item: item.label},
          onChanged: isEditing
              ? null
              : (value) {
                  if (value != null) onTypeChanged(value);
                },
        ),
        const SizedBox(height: 12),
        KeyedSubtree(
          key: ValueKey(available.map((item) => item.id).join('-')),
          child: AppDropdownField<String>(
            key: ValueKey('listing-category-${type.name}'),
            initialValue: selected,
            label: 'Category',
            options: {for (final item in available) '${item.id}': item.name},
            hint: available.isEmpty ? 'No categories available' : null,
            validator: (value) => available.any((item) => '${item.id}' == value)
                ? null
                : 'Select a category for this listing type.',
            onChanged: available.isEmpty
                ? null
                : (value) {
                    if (value != null) onCategoryChanged(value);
                  },
          ),
        ),
        if (available.isEmpty) ...[
          const SizedBox(height: 6),
          Text(
            'No categories are available for ${type.label.toLowerCase()} yet. Please contact the SETU team.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
        const SizedBox(height: 12),
        TextFormField(
          style: Theme.of(context).textTheme.bodyMedium,
          key: const Key('listing-title'),
          controller: title,
          maxLength: 80,
          textCapitalization: TextCapitalization.sentences,
          textInputAction: TextInputAction.next,
          decoration: const InputDecoration(
            labelText: 'Title',
            errorMaxLines: 3,
          ),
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
}

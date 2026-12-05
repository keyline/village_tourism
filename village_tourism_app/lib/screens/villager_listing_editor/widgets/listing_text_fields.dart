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
    required this.onCategoryChanged,
    required this.isEditing,
    required this.categories,
    super.key,
  });
  final TextEditingController title;
  final TextEditingController description;
  final ListingType type;
  final String? category;
  final ValueChanged<String> onCategoryChanged;
  final bool isEditing;
  final List<ListingCategory> categories;

  @override
  Widget build(BuildContext context) {
    final options = {
      for (final item in categories)
        if (item.type != null && (!isEditing || item.type == type))
          '${item.id}': item.name,
    };
    final selection = options.containsKey(category) ? category : null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppDropdownField<String>(
          key: ValueKey('listing-category-$selection'),
          initialValue: selection,
          label: 'Listing category',
          options: options,
          validator: (value) => value == null ? 'Select a category.' : null,
          onChanged: isEditing
              ? null
              : (value) {
                  if (value != null) onCategoryChanged(value);
                },
        ),
        if (isEditing && selection == null)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              'This listing category is inactive. Contact the SETU team to activate it before submitting.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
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

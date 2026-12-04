import 'package:flutter/material.dart';

import '../../../data/listing_editor_options.dart';
import '../../../models/listing.dart';
import '../../../models/villager_listing.dart';
import '../../../models/villager_registration.dart';
import '../../../widgets/workspace_body.dart';
import '../../../models/listing_category.dart';
import '../listing_editor_values.dart';
import 'listing_event_fields.dart';
import 'listing_photo_picker.dart';
import 'listing_price_fields.dart';
import 'listing_text_fields.dart';

class ListingEditorFields extends StatelessWidget {
  const ListingEditorFields({
    required this.values,
    required this.registration,
    required this.onChanged,
    required this.onSubmit,
    required this.onPhotoBusyChanged,
    required this.categories,
    required this.isSubmitting,
    this.item,
    this.error,
    super.key,
  });
  final ListingEditorValues values;
  final List<ListingCategory> categories;
  final VillagerRegistration registration;
  final VillagerListing? item;
  final void Function(VoidCallback) onChanged;
  final VoidCallback? onSubmit;
  final ValueChanged<bool> onPhotoBusyChanged;
  final String? error;
  final bool isSubmitting;

  @override
  Widget build(BuildContext context) {
    return WorkspaceBody(
      children: [
        Text(
          '${registration.village.name}, ${registration.village.state.label}',
          style: Theme.of(context).textTheme.titleSmall,
        ),
        const SizedBox(height: 4),
        Text(
          'New listings and edits stay hidden until manually approved.',
          style: Theme.of(context).textTheme.bodySmall,
        ),
        const SizedBox(height: 16),
        ListingTextFields(
          categories: categories,
          title: values.title,
          description: values.description,
          type: values.type,
          category: values.category,
          isEditing: item != null,
          onTypeChanged: (value) => onChanged(() {
            values.type = value;
            values.category = null;
            values.unit = listingPriceUnits[value]!.first;
          }),
          onCategoryChanged: (value) =>
              onChanged(() => values.category = value),
        ),
        const SizedBox(height: 8),
        ListingPriceFields(
          price: values.price,
          unit: values.unit,
          type: values.type,
          onUnitChanged: (value) => onChanged(() => values.unit = value),
        ),
        if (values.type == ListingType.event)
          ListingEventFields(
            venue: values.venue,
            start: values.start,
            end: values.end,
            onStartChanged: (value) => onChanged(() {
              values.start = value;
              if (values.end != null && !values.end!.isAfter(value)) {
                values.end = null;
              }
            }),
            onEndChanged: (value) => onChanged(() => values.end = value),
          ),
        const SizedBox(height: 16),
        ListingPhotoPicker(
          samplesOnly: true,
          onBusyChanged: onPhotoBusyChanged,
          photos: values.photos,
          onChanged: (value) => onChanged(() => values.photos = value),
        ),
        if (error != null)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Text(
              error!,
              style: Theme.of(context).textTheme.bodySmall
                  ?.copyWith(color: Theme.of(context).colorScheme.error),
            ),
          ),
        const SizedBox(height: 20),
        FilledButton(
          key: const Key('submit-listing'),
          onPressed: onSubmit,
          child: Text(
            isSubmitting
                ? 'Submitting...'
                : item?.status == ListingApprovalStatus.rejected
                ? 'Resubmit for review'
                : 'Submit for review',
          ),
        ),
      ],
    );
  }
}

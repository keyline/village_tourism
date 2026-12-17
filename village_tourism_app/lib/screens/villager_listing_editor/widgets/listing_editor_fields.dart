import 'package:flutter/material.dart';

import '../../../data/listing_editor_options.dart';
import '../../../models/listing.dart';
import '../../../models/villager_listing.dart';
import '../../../models/villager_registration.dart';
import '../../../widgets/workspace_body.dart';
import '../../../theme/app_theme.dart';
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
          registration.locationLabel,
          style: Theme.of(context).textTheme.titleSmall,
        ),
        const SizedBox(height: 4),
        Text(
          item?.status == ListingApprovalStatus.retired
              ? 'Review your saved details and submit for approval again.'
              : 'New listings and edits stay hidden until manually approved.',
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
          onCategoryChanged: (value) => onChanged(() {
            final category = categories.firstWhere(
              (item) => '${item.id}' == value,
            );
            values.category = value;
            if (values.type != category.type) {
              values.type = category.type!;
              values.unit = listingPriceUnits[values.type]!.first;
            }
          }),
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
        const SizedBox(height: 12),
        DecoratedBox(
          key: const Key('listing-photo-section'),
          decoration: BoxDecoration(
            color: Theme.of(context).cardTheme.color,
            border: Border.all(
              color: AppColors.forTheme(context, AppColors.line),
            ),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: ListingPhotoPicker(
              samplesOnly: true,
              onBusyChanged: onPhotoBusyChanged,
              photos: values.photos,
              onChanged: (value) => onChanged(() => values.photos = value),
            ),
          ),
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
        const SizedBox(height: 12),
        FilledButton(
          key: const Key('submit-listing'),
          onPressed: onSubmit,
          child: Text(
            isSubmitting
                ? 'Submitting...'
                : item?.status == ListingApprovalStatus.retired
                ? 'Reactivate for review'
                : item?.status == ListingApprovalStatus.rejected
                ? 'Resubmit for review'
                : 'Submit for review',
          ),
        ),
      ],
    );
  }
}

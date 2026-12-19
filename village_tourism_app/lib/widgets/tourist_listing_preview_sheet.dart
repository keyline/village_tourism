import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../models/tourist_listing.dart';
import '../navigator/app_routes.dart';
import '../theme/app_theme.dart';
import 'app_image.dart';
import 'listing_location.dart';
import 'listing_photo_placeholder.dart';
import 'listing_category_tags.dart';

Future<void> showTouristListingPreview(
  BuildContext context,
  TouristListing listing,
) async {
  FocusManager.instance.primaryFocus?.unfocus();
  final action = await showModalBottomSheet<({bool details, String? category})>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    useSafeArea: true,
    clipBehavior: Clip.antiAlias,
    constraints: BoxConstraints(
      maxWidth: 600,
      maxHeight: MediaQuery.sizeOf(context).height * .9,
    ),
    builder: (sheetContext) => TouristListingPreviewSheet(
      listing: listing,
      onViewDetails: () =>
          Navigator.pop(sheetContext, (details: true, category: null)),
      onCategorySelected: (category) =>
          Navigator.pop(sheetContext, (details: false, category: category)),
    ),
  );
  if (!context.mounted) return;
  if (action?.category case final String category) {
    openListingCategory(context, listing, category);
  } else if (action?.details == true) {
    context.pushNamed(
      AppRoutes.touristListingDetails,
      pathParameters: {'module': listing.module, 'contentId': '${listing.id}'},
    );
  }
}

class TouristListingPreviewSheet extends StatelessWidget {
  const TouristListingPreviewSheet({
    required this.listing,
    required this.onViewDetails,
    this.onCategorySelected,
    super.key,
  });
  final TouristListing listing;
  final VoidCallback onViewDetails;
  final ValueChanged<String>? onCategorySelected;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final shortDescription = listing.shortDescription.trim();
    final description = shortDescription.isNotEmpty
        ? shortDescription
        : listing.description.trim();
    final schedule = listing.details['When'];
    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: Stack(
                children: [
                  if (listing.photos.isNotEmpty)
                    AspectRatio(
                      aspectRatio: 1.7,
                      child: AppImage(
                        asset: listing.photos.first.thumbnailUrl,
                        fallback: ListingPhotoFallback(module: listing.module),
                      ),
                    )
                  else
                    SizedBox(
                      width: double.infinity,
                      child: ListingPhotoPlaceholder(module: listing.module),
                    ),
                  Positioned(
                    top: 8,
                    right: 8,
                    child: IconButton.filled(
                      onPressed: () => Navigator.pop(context),
                      tooltip: 'Close preview',
                      style: IconButton.styleFrom(
                        backgroundColor: Theme.of(context)
                            .scaffoldBackgroundColor,
                        foregroundColor: AppColors.forTheme(
                          context,
                          AppColors.ink,
                        ),
                        minimumSize: const Size(32, 32),
                        fixedSize: const Size(32, 32),
                        padding: EdgeInsets.zero,
                        tapTargetSize: MaterialTapTargetSize.padded,
                      ),
                      icon: const Icon(Icons.close, size: 18),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Text(
              listing.moduleLabel,
              style: text.labelMedium?.copyWith(
                color: AppColors.forTheme(context, JharkhandColors.primary),
              ),
            ),
            const SizedBox(height: 2),
            Text(listing.name, style: text.titleLarge),
            ListingLocation(listing: listing),
            if (listing.types.isNotEmpty)
              ListingCategoryTags(
                listing: listing,
                onSelected: onCategorySelected,
              ),
            if (description.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(
                description,
                maxLines: shortDescription.isEmpty ? 4 : null,
                overflow: shortDescription.isEmpty
                    ? TextOverflow.ellipsis
                    : null,
              ),
            ],
            if (schedule != null && schedule.isNotEmpty) ...[
              const SizedBox(height: 12),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.calendar_today_outlined,
                    size: 16,
                    color: AppColors.forTheme(context, JharkhandColors.primary),
                  ),
                  const SizedBox(width: 8),
                  Expanded(child: Text(schedule, style: text.bodyMedium)),
                ],
              ),
            ],
            const Divider(height: 24),
            FilledButton.icon(
              onPressed: onViewDetails,
              label: const Text('View full details'),
              icon: const Icon(Icons.arrow_forward_rounded, size: 16),
              iconAlignment: IconAlignment.end,
            ),
          ],
        ),
      ),
    );
  }
}

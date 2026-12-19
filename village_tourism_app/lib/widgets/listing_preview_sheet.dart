import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../models/listing.dart';
import '../navigator/app_routes.dart';
import '../theme/app_theme.dart';
import 'app_image.dart';
import 'listing_price.dart';

void showListingPreview(BuildContext context, Listing listing) {
  FocusManager.instance.primaryFocus?.unfocus();
  showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    useSafeArea: true,
    clipBehavior: Clip.antiAlias,
    constraints: BoxConstraints(
      maxWidth: 600,
      maxHeight: MediaQuery.sizeOf(context).height * 0.9,
    ),
    builder: (sheetContext) => ListingPreviewSheet(
      listing: listing,
      onViewDetails: () {
        Navigator.pop(sheetContext);
        context.pushNamed(
          AppRoutes.listingDetails,
          pathParameters: {AppRoutes.listingIdParameter: listing.id},
        );
      },
    ),
  );
}

class ListingPreviewSheet extends StatelessWidget {
  const ListingPreviewSheet({
    required this.listing,
    required this.onViewDetails,
    super.key,
  });

  final Listing listing;
  final VoidCallback onViewDetails;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(18),
              child: Stack(
                children: [
                  AspectRatio(
                    aspectRatio: 1.7,
                    child: AppImage(asset: listing.image),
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
            const SizedBox(height: 18),
            Text(
              '${listing.category} · ${listing.village.name}, ${listing.state.label}',
              style: text.bodySmall?.copyWith(
                color: AppColors.forTheme(context, AppColors.terracotta),
              ),
            ),
            const SizedBox(height: 8),
            Text(listing.title, style: text.titleLarge),
            const SizedBox(height: 8),
            Text('Hosted by ${listing.host}', style: text.bodySmall),
            const SizedBox(height: 16),
            Text(listing.description),
            if (listing.eventDate != null) ...[
              const SizedBox(height: 16),
              Text(
                DateFormat('EEEE, d MMM yyyy · h:mm a')
                    .format(listing.eventDate!),
                style: text.titleSmall,
              ),
            ],
            const Divider(height: 32),
            Text(
              '${listingPrice(listing)}${listing.priceUnit.isEmpty ? '' : ' / ${listing.priceUnit}'}',
              style: text.titleMedium?.copyWith(
                color: AppColors.forTheme(context, JharkhandColors.primary),
              ),
            ),
            const SizedBox(height: 16),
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

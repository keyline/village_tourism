import 'package:flutter/material.dart';

import '../../../models/tourist_listing.dart';
import '../../../theme/app_theme.dart';
import '../../../widgets/listing_description.dart';
import '../../../widgets/listing_photo_placeholder.dart';
import '../../../widgets/listing_location.dart';
import '../../../widgets/listing_category_tags.dart';
import '../../../widgets/listing_community_tags.dart';
import '../../villager_content/content_preview_media.dart';
import 'listing_photo_gallery.dart';
import 'listing_travel_connections.dart';
import 'nearby_accommodations_section.dart';

class ListingDetailsContent extends StatelessWidget {
  const ListingDetailsContent({
    required this.listing,
    required this.onRefresh,
    this.gallery,
    this.ownerStatus,
    super.key,
  });

  final TouristListing listing;
  final Future<void> Function() onRefresh;
  final Widget? gallery;
  final Widget? ownerStatus;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return RefreshIndicator(
      onRefresh: onRefresh,
      child: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 840),
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            children: [
              if (ownerStatus != null) ...[
                ownerStatus!,
                const SizedBox(height: 8),
              ],
              if (gallery != null)
                gallery!
              else if (listing.photos.isNotEmpty) ...[
                ListingPhotoGallery(
                  key: ValueKey(listing.key),
                  module: listing.module,
                  photos: listing.photos.map((photo) => photo.url).toList(),
                ),
                if (listing.photos.any((photo) => photo.description.isNotEmpty))
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      listing.photos
                          .where((photo) => photo.description.isNotEmpty)
                          .map((photo) => photo.description)
                          .join(' · '),
                      style: text.bodySmall,
                    ),
                  ),
              ] else
                ListingPhotoPlaceholder(module: listing.module),
              const SizedBox(height: 10),
              Text(
                listing.moduleLabel,
                style: text.labelMedium?.copyWith(
                  color: Theme.of(context).colorScheme.primary,
                ),
              ),
              const SizedBox(height: 2),
              Text(listing.name, style: text.titleLarge),
              ListingLocation(listing: listing),
              if (listing.types.isNotEmpty)
                ListingCategoryTags(
                  listing: listing,
                  interactive: ownerStatus == null,
                ),
              if (listing.description.isNotEmpty) ...[
                const SizedBox(height: 12),
                ListingDescription(
                  text: listing.description,
                  html: listing.descriptionHtml,
                ),
              ],
              if (listing.details.isNotEmpty) ...[
                const SizedBox(height: 16),
                for (final entry in listing.details.entries)
                  Container(
                    margin: const EdgeInsets.only(bottom: 6),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.forTheme(context, AppColors.panel),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: AppColors.forTheme(context, AppColors.line),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          entry.key,
                          style: text.labelMedium?.copyWith(
                            color: AppColors.forTheme(context, AppColors.muted),
                          ),
                        ),
                        const SizedBox(height: 4),
                        if (entry.key == 'Communities' &&
                            listing.communities.isNotEmpty)
                          ListingCommunityTags(
                            listing: listing,
                            interactive: ownerStatus == null,
                          )
                        else
                          Text(entry.value, style: text.bodyMedium),
                      ],
                    ),
                  ),
              ],
              if ((listing.email ?? '').isNotEmpty ||
                  (listing.website ?? '').isNotEmpty) ...[
                const SizedBox(height: 16),
                Text('Contact & links', style: text.titleSmall),
                const SizedBox(height: 4),
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  children: [
                    if ((listing.email ?? '').isNotEmpty)
                      OutlinedButton.icon(
                        onPressed: () => openContentLink(
                          context,
                          Uri(scheme: 'mailto', path: listing.email),
                        ),
                        icon: const Icon(Icons.mail_outline, size: 16),
                        label: const Text('Email'),
                      ),
                    if (Uri.tryParse(listing.website ?? '') case final Uri uri
                        when ['http', 'https'].contains(uri.scheme))
                      OutlinedButton.icon(
                        onPressed: () => openContentLink(context, uri),
                        icon: const Icon(Icons.open_in_new, size: 16),
                        label: const Text('Website'),
                      ),
                  ],
                ),
              ],
              ListingTravelConnections(listing: listing),
              if (listing.videos.isNotEmpty) ...[
                const SizedBox(height: 16),
                Text('Videos', style: text.titleSmall),
                ContentPreviewVideos(urls: listing.videos),
              ],
              if (ownerStatus == null && listing.module != 'accommodations')
                NearbyAccommodationsSection(
                  key: ObjectKey(listing),
                  listing: listing,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

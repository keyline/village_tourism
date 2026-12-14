import 'package:flutter/material.dart';

import '../models/tourist_listing.dart';
import '../theme/app_theme.dart';
import '../theme/listing_icons.dart';
import 'app_image.dart';

class TouristListingCard extends StatelessWidget {
  const TouristListingCard({
    required this.listing,
    required this.onTap,
    super.key,
  });
  final TouristListing listing;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final location = [
      ...listing.villages.take(1),
      listing.district,
      listing.state,
    ].where((value) => value.isNotEmpty).toSet().join(', ');
    final thumbnail = ClipRRect(
      borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
      child: AspectRatio(
        aspectRatio: 16 / 9,
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (listing.photos.isEmpty)
              ColoredBox(
                color: AppColors.sage,
                child: Icon(
                  listingModuleIcon(listing.module),
                  color: AppColors.forest,
                ),
              )
            else
              AppImage(asset: listing.photos.first.thumbnailUrl),
            Positioned(
              top: 8,
              left: 8,
              right: 8,
              child: Align(
                alignment: Alignment.topLeft,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: .96),
                    borderRadius: BorderRadius.circular(5),
                  ),
                  child: Text(
                    listing.moduleLabel,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: text.labelSmall?.copyWith(
                      color: AppColors.forest,
                      letterSpacing: 0,
                      height: 1.2,
                    ),
                  ),
                ),
              ),
            ),
            if (listing.photos.length > 1)
              Positioned(
                bottom: 6,
                right: 6,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 5,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: .65),
                    borderRadius: BorderRadius.circular(5),
                  ),
                  child: Semantics(
                    label: '${listing.photos.length} photos',
                    excludeSemantics: true,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.photo_library_outlined,
                          size: 10,
                          color: Colors.white,
                        ),
                        const SizedBox(width: 3),
                        Text(
                          '${listing.photos.length}',
                          style: text.labelSmall?.copyWith(
                            color: Colors.white,
                            fontSize: 9,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          listing.name,
          style: text.titleSmall?.copyWith(fontSize: 13, height: 1.3),
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
        if (location.isNotEmpty) ...[
          const SizedBox(height: 4),
          Text(
            location,
            style: text.bodySmall?.copyWith(fontSize: 10.5, height: 1.35),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ],
        if (listing.types.isNotEmpty) ...[
          const SizedBox(height: 5),
          Text(
            listing.types.join(' \u00b7 '),
            style: text.labelSmall?.copyWith(
              color: AppColors.terracotta,
              letterSpacing: 0,
              height: 1.3,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ],
    );
    return Material(
      color: Colors.white,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: AppColors.line),
      ),
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            thumbnail,
            Padding(padding: const EdgeInsets.all(10), child: content),
          ],
        ),
      ),
    );
  }
}

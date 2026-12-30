import 'package:flutter/material.dart';

import '../models/tourist_listing.dart';
import '../theme/app_theme.dart';
import '../theme/heritage_theme.dart';
import 'app_image.dart';
import 'listing_photo_placeholder.dart';

class TouristListingCard extends StatelessWidget {
  const TouristListingCard({
    required this.listing,
    required this.onTap,
    this.featured = false,
    super.key,
  });
  final TouristListing listing;
  final VoidCallback onTap;
  final bool featured;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final isJharkhand = HeritageIdentity.of(context).usesXdDesign;
    final isJharkhandGrid = isJharkhand && !featured;
    final isJharkhandFeatured = isJharkhand && featured;
    final scale = (MediaQuery.sizeOf(context).width / 430).clamp(.65, 1.2);
    final radius = isJharkhandGrid
        ? 9 * scale
        : isJharkhand
        ? 6.0
        : 18.0;
    final location = [
      ...listing.villages.take(1),
      listing.district,
      listing.state,
    ].where((value) => value.isNotEmpty).toSet().join(', ');
    final photoPlaceholder = ListingPhotoFallback(
      module: listing.module,
      iconSize: 58 * scale,
    );
    final thumbnail = ClipRRect(
      borderRadius: isJharkhandGrid
          ? BorderRadius.circular(radius)
          : BorderRadius.vertical(top: Radius.circular(radius)),
      child: AspectRatio(
        aspectRatio: isJharkhandGrid
            ? 182 / 169
            : isJharkhand
            ? 1.45
            : 16 / 9,
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (listing.photos.isEmpty)
              photoPlaceholder
            else
              AppImage(
                asset: listing.photos.first.thumbnailUrl,
                thumbnail: true,
                fallback: photoPlaceholder,
              ),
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
                    color: AppColors.imageTagBackground,
                    borderRadius: BorderRadius.circular(15),
                  ),
                  child: Text(
                    listing.moduleLabel,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: text.labelSmall?.copyWith(
                      color: AppColors.imageTagText,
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
          style: text.titleSmall?.copyWith(
            fontSize: isJharkhandGrid
                ? 15 * scale
                : isJharkhandFeatured
                ? 18 * scale
                : featured
                ? 16
                : 13,
            height: isJharkhandGrid
                ? 19 / 15
                : isJharkhandFeatured
                ? 23 / 18
                : 1.3,
            letterSpacing: isJharkhand ? 0 : null,
            color: isJharkhandGrid
                ? JharkhandColors.primary
                : featured
                ? AppColors.forTheme(context, AppColors.panel)
                : AppColors.forTheme(context, AppColors.ink),
          ),
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
        if (location.isNotEmpty) ...[
          SizedBox(
            height: isJharkhandGrid
                ? 2 * scale
                : isJharkhandFeatured
                ? 0
                : 4,
          ),
          Text(
            location,
            style: text.bodySmall?.copyWith(
              fontSize: isJharkhandGrid
                  ? 14 * scale
                  : isJharkhandFeatured
                  ? 13 * scale
                  : 10.5,
              fontWeight: isJharkhand ? FontWeight.w500 : null,
              letterSpacing: isJharkhand ? 0 : null,
              height: isJharkhandGrid
                  ? 18 / 14
                  : isJharkhandFeatured
                  ? 17 / 13
                  : 1.35,
              color: isJharkhandGrid
                  ? JharkhandColors.olive
                  : featured
                  ? isJharkhand
                        ? const Color(0xFFCCB58B)
                        : const Color(0xFFE3E4CE)
                  : AppColors.forTheme(context, AppColors.muted),
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
        if (listing.distanceKm case final distance?) ...[
          const SizedBox(height: 4),
          Text(
            distance < 1
                ? 'Less than 1 km away'
                : 'About ${distance.toStringAsFixed(1)} km away',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: text.bodySmall?.copyWith(
              color: featured
                  ? AppColors.forTheme(context, AppColors.panel)
                  : AppColors.forTheme(context, AppColors.muted),
            ),
          ),
        ],
        if (listing.types.isNotEmpty) ...[
          SizedBox(
            height: isJharkhandGrid
                ? 2 * scale
                : isJharkhandFeatured
                ? 8 * scale
                : 5,
          ),
          Text(
            listing.types.join(' \u00b7 '),
            style: text.labelSmall?.copyWith(
              fontSize: isJharkhand ? 9 * scale : null,
              fontWeight: isJharkhand ? FontWeight.w500 : null,
              color: featured
                  ? isJharkhand
                        ? const Color(0xFFEBDEC7)
                        : const Color(0xFFE5C58C)
                  : isJharkhand
                  ? JharkhandColors.gold
                  : AppColors.terracotta,
              letterSpacing: 0,
              height: isJharkhand ? 11 / 9 : 1.3,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ],
    );
    return Material(
      color: isJharkhandGrid
          ? Colors.transparent
          : featured
          ? isJharkhand
                ? listing.module == 'attractions'
                      ? JharkhandColors.primary
                      : JharkhandColors.olive
                : JharkhandColors.primary
          : AppColors.forTheme(context, AppColors.panel),
      clipBehavior: isJharkhandGrid ? Clip.none : Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(radius),
        side: isJharkhandGrid
            ? BorderSide.none
            : BorderSide(color: AppColors.forTheme(context, AppColors.line)),
      ),
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (isJharkhandGrid)
              Container(
                padding: EdgeInsets.all(2 * scale),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(radius),
                  border: Border.all(color: JharkhandColors.gold, width: scale),
                ),
                child: thumbnail,
              )
            else
              thumbnail,
            Padding(
              padding: isJharkhandGrid
                  ? EdgeInsets.only(top: 8 * scale)
                  : isJharkhandFeatured
                  ? EdgeInsets.fromLTRB(
                      14 * scale,
                      8 * scale,
                      14 * scale,
                      13 * scale,
                    )
                  : const EdgeInsets.all(10),
              child: content,
            ),
          ],
        ),
      ),
    );
  }
}

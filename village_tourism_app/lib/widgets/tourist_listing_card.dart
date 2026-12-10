import 'package:flutter/material.dart';

import '../models/tourist_listing.dart';
import '../theme/app_theme.dart';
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
      borderRadius: BorderRadius.circular(10),
      child: SizedBox(
        width: 100,
        height: 112,
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (listing.photos.isEmpty)
              const ColoredBox(
                color: AppColors.sage,
                child: Icon(Icons.landscape_outlined, color: AppColors.forest),
              )
            else
              AppImage(asset: listing.photos.first.thumbnailUrl),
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
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(
          listing.moduleLabel,
          style: text.labelSmall?.copyWith(
            color: AppColors.forest,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          listing.name,
          style: text.titleSmall?.copyWith(fontSize: 14),
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
        if (location.isNotEmpty) ...[
          const SizedBox(height: 5),
          Text(
            location,
            style: text.bodySmall,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ],
        if (listing.types.isNotEmpty) ...[
          const SizedBox(height: 6),
          Text(
            listing.types.join(' \u00b7 '),
            style: text.labelSmall?.copyWith(color: AppColors.terracotta),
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
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: AppColors.line),
      ),
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              thumbnail,
              const SizedBox(width: 12),
              Expanded(child: content),
            ],
          ),
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../models/villager_listing.dart';
import '../../../navigator/app_routes.dart';
import '../../../theme/app_theme.dart';
import '../../../widgets/app_image.dart';
import '../../../widgets/listing_approval_badge.dart';
import '../../../widgets/listing_price.dart';

class WorkspaceListingCard extends StatelessWidget {
  const WorkspaceListingCard({required this.item, super.key});
  final VillagerListing item;

  @override
  Widget build(BuildContext context) {
    final listing = item.listing;
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Card(
        margin: EdgeInsets.zero,
        elevation: 0,
        color: Theme.of(context).cardTheme.color,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: AppColors.forTheme(context, AppColors.line)),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => context.pushNamed(
            AppRoutes.villagerListingDetails,
            pathParameters: {AppRoutes.listingIdParameter: listing.id},
          ),
          child: Padding(
            padding: const EdgeInsets.all(10),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: SizedBox(
                    width: 68,
                    height: 76,
                    child: AppImage(asset: listing.image, thumbnail: true),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(listing.title, style: text.titleSmall),
                      const SizedBox(height: 3),
                      Text(
                        '${listing.type.label} · ${listingPrice(listing)}${listing.priceUnit.isEmpty ? '' : ' / ${listing.priceUnit}'}',
                        style: text.bodySmall,
                      ),
                      const SizedBox(height: 6),
                      ListingApprovalBadge(status: item.status),
                    ],
                  ),
                ),
                Icon(
                  Icons.chevron_right_rounded,
                  size: 18,
                  color: AppColors.forTheme(context, AppColors.muted),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

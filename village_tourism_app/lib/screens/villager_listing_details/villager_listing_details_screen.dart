import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/villager_workspace_provider.dart';
import '../../models/listing.dart';
import '../../widgets/listing_approval_badge.dart';
import '../../widgets/listing_price.dart';
import '../../widgets/workspace_body.dart';
import '../../widgets/workspace_page.dart';
import '../villager_workspace/widgets/workspace_load_status.dart';
import '../listing_details/widgets/listing_event_schedule.dart';
import '../listing_details/widgets/listing_photo_gallery.dart';
import '../not_found/not_found_screen.dart';
import 'widgets/villager_listing_actions.dart';

class VillagerListingDetailsScreen extends StatelessWidget {
  const VillagerListingDetailsScreen({required this.listingId, super.key});
  final String listingId;

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<VillagerWorkspaceProvider>();
    if (!provider.canManage) return const SizedBox.shrink();
    if (!provider.hasLoaded) {
      return const WorkspacePage(
        title: 'My listings',
        child: WorkspaceLoadStatus(),
      );
    }
    final item = provider.listingById(listingId);
    if (item == null) return const NotFoundScreen();
    final listing = item.listing;
    final text = Theme.of(context).textTheme;
    return WorkspacePage(
      title: 'My listing',
      child: WorkspaceBody(
        children: [
          ListingPhotoGallery(photos: listing.photos),
          const SizedBox(height: 12),
          Align(
            alignment: Alignment.centerLeft,
            child: ListingApprovalBadge(status: item.status),
          ),
          const SizedBox(height: 6),
          Text(item.status.description, style: text.bodySmall),
          if (item.rejectionReason.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                'Review feedback: ${item.rejectionReason}',
                style: text.bodyMedium,
              ),
            ),
          const SizedBox(height: 14),
          Text(listing.title, style: text.titleMedium),
          const SizedBox(height: 4),
          Text(
            '${listing.type.label} · ${listing.category}',
            style: text.bodySmall,
          ),
          Text(
            '${listing.village.name}, ${listing.state.label}',
            style: text.bodySmall,
          ),
          const SizedBox(height: 8),
          Text(
            '${listingPrice(listing)}${listing.priceUnit.isEmpty ? '' : ' / ${listing.priceUnit}'}',
            style: text.titleSmall,
          ),
          const Divider(height: 24),
          Text(listing.description, style: text.bodyMedium),
          if (listing.type == ListingType.event) ...[
            const SizedBox(height: 16),
            ListingEventSchedule(listing: listing),
          ],
          const SizedBox(height: 20),
          VillagerListingActions(item: item),
        ],
      ),
    );
  }
}

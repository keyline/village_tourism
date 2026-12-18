import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../models/listing.dart';
import '../../navigator/app_routes.dart';
import '../../theme/heritage_theme.dart';
import 'widgets/listing_event_schedule.dart';
import 'widgets/listing_host_card.dart';
import 'widgets/listing_photo_gallery.dart';
import 'widgets/listing_summary.dart';
import 'widgets/listing_action_bar.dart';

class ListingDetailsScreen extends StatelessWidget {
  const ListingDetailsScreen({required this.listing, super.key});

  final Listing listing;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return HeritageScaffold(
      bottomNavigationBar: ListingActionBar(listing: listing),
      appBar: AppBar(
        flexibleSpace: const HeritageAppBarBackground(),
        actions: heritageAppBarActions(context),
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        surfaceTintColor: Colors.transparent,
        title: Text(
          'Listing details',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style:
              Theme.of(context).appBarTheme.titleTextStyle ??
              text.titleSmall?.copyWith(
                color: Theme.of(context).colorScheme.primary,
              ),
        ),
        leading: IconButton(
          tooltip: 'Back',
          icon: const Icon(Icons.arrow_back_rounded, size: 21),
          onPressed: () {
            if (context.canPop()) {
              context.pop();
            } else {
              context.goNamed(AppRoutes.explore);
            }
          },
        ),
      ),
      body: SafeArea(
        top: false,
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 840),
            child: SingleChildScrollView(
              key: ValueKey('listing-${listing.id}'),
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ListingPhotoGallery(
                    key: ValueKey(listing.id),
                    photos: listing.photos,
                  ),
                  const SizedBox(height: 16),
                  ListingSummary(listing: listing),
                  const Divider(height: 28),
                  Text('About this listing', style: text.titleSmall),
                  const SizedBox(height: 6),
                  Text(listing.description, style: text.bodyMedium),
                  if (listing.type == ListingType.event &&
                      listing.eventDate != null) ...[
                    const SizedBox(height: 20),
                    ListingEventSchedule(listing: listing),
                  ],
                  const SizedBox(height: 20),
                  Text('Meet your host', style: text.titleSmall),
                  const SizedBox(height: 8),
                  ListingHostCard(listing: listing),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

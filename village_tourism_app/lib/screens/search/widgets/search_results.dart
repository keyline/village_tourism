import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../models/listing.dart';
import '../../../navigator/app_routes.dart';
import '../../../widgets/discovery_empty_state.dart';
import '../../../widgets/discovery_results_header.dart';
import '../../../widgets/listing_grid.dart';

class SearchResults extends StatelessWidget {
  const SearchResults({
    required this.listings,
    required this.isFiltered,
    required this.stateLabel,
    required this.onReset,
    super.key,
  });

  final List<Listing> listings;
  final bool isFiltered;
  final String stateLabel;
  final VoidCallback onReset;

  @override
  Widget build(BuildContext context) {
    return SliverMainAxisGroup(
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
          sliver: SliverToBoxAdapter(
            child: DiscoveryResultsHeader(
              title: 'Search results',
              showCount: true,
              isFiltered: isFiltered,
              nearestFirst: false,
              resultCount: listings.length,
              onReset: onReset,
            ),
          ),
        ),
        if (listings.isEmpty)
          SliverToBoxAdapter(
            child: DiscoveryEmptyState(
              stateLabel: stateLabel,
              onReset: onReset,
            ),
          )
        else
          ListingGrid(
            listings: listings,
            onListingTap: (listing) {
              FocusManager.instance.primaryFocus?.unfocus();
              context.pushNamed(
                AppRoutes.listingDetails,
                pathParameters: {AppRoutes.listingIdParameter: listing.id},
              );
            },
          ),
        const SliverToBoxAdapter(child: SizedBox(height: 24)),
      ],
    );
  }
}

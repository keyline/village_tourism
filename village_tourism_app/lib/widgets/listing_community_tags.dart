import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../models/tourist_listing.dart';
import '../navigator/app_routes.dart';

class ListingCommunityTags extends StatelessWidget {
  const ListingCommunityTags({required this.listing, super.key});

  final TouristListing listing;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 6,
      runSpacing: 4,
      children: [
        for (final community in listing.communities.toSet())
          ActionChip(
            tooltip: 'Browse community: $community',
            label: Text(
              community,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            labelStyle: Theme.of(context).textTheme.labelMedium,
            visualDensity: VisualDensity.compact,
            padding: const EdgeInsets.symmetric(horizontal: 6),
            onPressed: () {
              FocusManager.instance.primaryFocus?.unfocus();
              context.pushNamed(
                AppRoutes.search,
                queryParameters: {
                  'module': 'tours',
                  'community': community,
                  'q': '',
                },
              );
            },
          ),
      ],
    );
  }
}

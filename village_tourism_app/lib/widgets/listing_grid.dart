import 'package:flutter/material.dart';

import '../models/listing.dart';
import 'listing_card.dart';

class ListingGrid extends StatelessWidget {
  const ListingGrid({
    required this.listings,
    required this.onListingTap,
    super.key,
  });

  final List<Listing> listings;
  final ValueChanged<Listing> onListingTap;

  @override
  Widget build(BuildContext context) {
    return SliverPadding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
      sliver: SliverLayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.crossAxisExtent;
          final scale = MediaQuery.textScalerOf(context).scale(12) / 12;
          final columns = width < 260 || scale >= 1.7
              ? 1
              : width >= 800
              ? 4
              : width >= 580
              ? 3
              : 2;
          final rows = (listings.length / columns).ceil();
          return SliverList.builder(
            itemCount: rows,
            itemBuilder: (context, row) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 10,
                  children: [
                    for (var column = 0; column < columns; column++)
                      Expanded(
                        child: row * columns + column >= listings.length
                            ? const SizedBox.shrink()
                            : ListingCard(
                                listing: listings[row * columns + column],
                                onTap: () => onListingTap(
                                  listings[row * columns + column],
                                ),
                              ),
                      ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

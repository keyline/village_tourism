import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../data/tourist_catalog_repository.dart';
import '../../../models/listing_coordinates.dart';
import '../../../models/tourist_listing.dart';
import '../../../theme/heritage_theme.dart';
import '../../../widgets/tourist_listing_card.dart';
import '../../../widgets/tourist_listing_preview_sheet.dart';

class NearbyListingCategories extends StatelessWidget {
  const NearbyListingCategories({required this.listing, super.key});

  final TouristListing listing;

  ListingCoordinates? get _point {
    final latitude = listing.latitude;
    final longitude = listing.longitude;
    if (latitude == null || longitude == null) return null;
    final point = ListingCoordinates(latitude, longitude);
    return point.isValid ? point : null;
  }

  @override
  Widget build(BuildContext context) {
    final point = _point;
    if (point == null && (listing.districtId ?? 0) <= 0) {
      return const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Divider(height: 32),
          Text('Nearby listings'),
          Text('Location information is unavailable for this listing.'),
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (point == null) ...[
          const SizedBox(height: 16),
          Text(
            'Exact location unavailable. Showing listings in the same district.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
        for (final module in [
          'accommodations',
          ...touristListingModules.keys.where(
            (module) => module != 'accommodations',
          ),
        ])
          if (module != listing.module)
            _NearbyCategorySection(
              key: ValueKey('nearby-category-$module'),
              listing: listing,
              module: module,
              point: point,
            ),
      ],
    );
  }
}

class _NearbyCategorySection extends StatefulWidget {
  const _NearbyCategorySection({
    required this.listing,
    required this.module,
    required this.point,
    super.key,
  });

  final TouristListing listing;
  final String module;
  final ListingCoordinates? point;

  @override
  State<_NearbyCategorySection> createState() => _NearbyCategorySectionState();
}

class _NearbyCategorySectionState extends State<_NearbyCategorySection> {
  late Future<TouristCatalogPage> _listings;

  String get _label =>
      listingModuleLabel(widget.module, plural: true).toLowerCase();

  Future<TouristCatalogPage> _load() =>
      context.read<TouristCatalogRepository>().fetchListings(
        filters: {
          'module': widget.module,
          if (widget.point case final point?) ...{
            'latitude': point.latitude,
            'longitude': point.longitude,
            'radius_km': 50,
            'sort': 'nearest',
          } else ...{
            'district_id': widget.listing.districtId,
            if ((widget.listing.stateId ?? 0) > 0)
              'state_id': widget.listing.stateId,
            'sort': 'newest',
          },
        },
      );

  @override
  void initState() {
    super.initState();
    _listings = _load();
  }

  @override
  void didUpdateWidget(_NearbyCategorySection oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.listing != widget.listing ||
        oldWidget.module != widget.module) {
      _listings = _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final screenWidth = MediaQuery.sizeOf(context).width;
    final scale = (screenWidth / 430).clamp(.65, 1.2);
    final regional = HeritageIdentity.of(context).usesXdDesign;
    final spacing = regional ? 15 * scale : 10.0;
    final padding = regional ? 20 * scale : 16.0;
    final gridWidth = screenWidth.clamp(0.0, 1040.0) - 2 * padding;
    final columns = (gridWidth / 180).floor().clamp(2, 4);
    final cardWidth = (gridWidth - (columns - 1) * spacing) / columns;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Divider(height: 32),
        Text('Nearby $_label', style: text.titleMedium),
        const SizedBox(height: 4),
        Text(
          widget.point != null
              ? 'Within 50 km of this place'
              : widget.listing.district.isNotEmpty
              ? 'In ${widget.listing.district} district'
              : 'In this district',
          style: text.bodySmall,
        ),
        const SizedBox(height: 12),
        FutureBuilder<TouristCatalogPage>(
          key: ObjectKey(widget.listing),
          future: _listings,
          builder: (context, snapshot) {
            if (snapshot.connectionState != ConnectionState.done) {
              return const Padding(
                padding: EdgeInsets.symmetric(vertical: 16),
                child: Center(child: CircularProgressIndicator()),
              );
            }
            if (snapshot.hasError) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Could not load nearby $_label.'),
                  TextButton(
                    onPressed: () => setState(() {
                      _listings = _load();
                    }),
                    key: ValueKey('nearby-${widget.module}-retry'),
                    child: const Text('Retry'),
                  ),
                ],
              );
            }
            final listings = snapshot.data!.items.take(4).toList();
            if (listings.isEmpty) {
              return Text(
                widget.point != null
                    ? 'No $_label listed within 50 km of this place.'
                    : 'No $_label listed in this district yet.',
              );
            }
            return SingleChildScrollView(
              key: ValueKey('nearby-category-${widget.module}-scroll'),
              scrollDirection: Axis.horizontal,
              child: IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: spacing,
                  children: [
                    for (final listing in listings)
                      SizedBox(
                        width: cardWidth,
                        child: TouristListingCard(
                          listing: listing,
                          onTap: () =>
                              showTouristListingPreview(context, listing),
                        ),
                      ),
                  ],
                ),
              ),
            );
          },
        ),
      ],
    );
  }
}

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../data/tourist_catalog_repository.dart';
import '../../../models/tourist_listing.dart';
import '../../../widgets/tourist_listing_card.dart';
import '../../../widgets/tourist_listing_preview_sheet.dart';

class NearbyAccommodationsSection extends StatefulWidget {
  const NearbyAccommodationsSection({required this.listing, super.key});

  final TouristListing listing;

  @override
  State<NearbyAccommodationsSection> createState() =>
      _NearbyAccommodationsSectionState();
}

class _NearbyAccommodationsSectionState
    extends State<NearbyAccommodationsSection> {
  late Future<TouristCatalogPage> _stays;

  bool get _hasArea => (widget.listing.districtId ?? 0) > 0;

  Future<TouristCatalogPage> _load() =>
      context.read<TouristCatalogRepository>().fetchListings(
        filters: {
          'module': 'accommodations',
          'district_id': widget.listing.districtId,
          if ((widget.listing.stateId ?? 0) > 0)
            'state_id': widget.listing.stateId,
          'sort': 'newest',
        },
      );

  @override
  void initState() {
    super.initState();
    if (_hasArea) _stays = _load();
  }

  @override
  void didUpdateWidget(NearbyAccommodationsSection oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_hasArea && oldWidget.listing != widget.listing) _stays = _load();
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Divider(height: 32),
        Text('Nearby accommodations', style: text.titleMedium),
        if (widget.listing.district.isNotEmpty) ...[
          const SizedBox(height: 4),
          Text('In ${widget.listing.district} district', style: text.bodySmall),
        ],
        const SizedBox(height: 12),
        if (!_hasArea)
          const Text('Location information is unavailable for this listing.')
        else
          FutureBuilder<TouristCatalogPage>(
            key: ObjectKey(widget.listing),
            future: _stays,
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
                    const Text('Could not load nearby accommodations.'),
                    TextButton(
                      onPressed: () => setState(() {
                        _stays = _load();
                      }),
                      child: const Text('Retry accommodation'),
                    ),
                  ],
                );
              }
              final stays = snapshot.data!.items.take(4).toList();
              if (stays.isEmpty) {
                return const Text('No accommodations listed in this area yet.');
              }
              return LayoutBuilder(
                builder: (context, constraints) {
                  final columns = (constraints.maxWidth / 180).floor().clamp(
                    2,
                    4,
                  );
                  return Column(
                    children: [
                      for (
                        var start = 0;
                        start < stays.length;
                        start += columns
                      )
                        Padding(
                          padding: EdgeInsets.only(top: start == 0 ? 0 : 10),
                          child: IntrinsicHeight(
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              spacing: 10,
                              children: [
                                for (var column = 0; column < columns; column++)
                                  Expanded(
                                    child: start + column >= stays.length
                                        ? const SizedBox.shrink()
                                        : TouristListingCard(
                                            listing: stays[start + column],
                                            onTap: () =>
                                                showTouristListingPreview(
                                                  context,
                                                  stays[start + column],
                                                ),
                                          ),
                                  ),
                              ],
                            ),
                          ),
                        ),
                    ],
                  );
                },
              );
            },
          ),
      ],
    );
  }
}

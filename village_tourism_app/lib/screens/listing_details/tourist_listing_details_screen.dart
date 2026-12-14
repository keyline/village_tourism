import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../widgets/listing_description.dart';
import '../../widgets/listing_photo_placeholder.dart';
import '../../data/tourist_catalog_repository.dart';
import '../../models/tourist_listing.dart';
import '../../navigator/app_routes.dart';
import '../../service/api_error.dart';
import '../../theme/app_theme.dart';
import '../../widgets/listing_location.dart';
import '../../widgets/listing_category_tags.dart';
import '../../widgets/listing_community_tags.dart';
import '../villager_content/content_preview_media.dart';
import 'widgets/listing_photo_gallery.dart';
import 'widgets/listing_travel_connections.dart';
import 'widgets/nearby_accommodations_section.dart';
import 'widgets/tourist_listing_action_bar.dart';

class TouristListingDetailsScreen extends StatefulWidget {
  const TouristListingDetailsScreen({
    required this.module,
    required this.id,
    super.key,
  });
  final String module;
  final int id;
  @override
  State<TouristListingDetailsScreen> createState() =>
      _TouristListingDetailsScreenState();
}

class _TouristListingDetailsScreenState
    extends State<TouristListingDetailsScreen> {
  late Future<TouristListing> _listing;
  Future<TouristListing> _load() => context
      .read<TouristCatalogRepository>()
      .fetchListing(widget.module, widget.id);

  @override
  void initState() {
    super.initState();
    _listing = _load();
  }

  @override
  void didUpdateWidget(TouristListingDetailsScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.module != widget.module || oldWidget.id != widget.id) {
      _listing = _load();
    }
  }

  Future<void> _refresh() async {
    setState(() {
      _listing = _load();
    });
    await _listing.then<void>((_) {}).catchError((Object _) {});
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(
        title: FutureBuilder<TouristListing>(
          key: ValueKey((widget.module, widget.id)),
          future: _listing,
          builder: (context, snapshot) => Text(
            snapshot.data?.name ?? 'Listing details',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        leading: BackButton(
          onPressed: () => context.canPop()
              ? context.pop()
              : context.goNamed(AppRoutes.explore),
        ),
      ),
      bottomNavigationBar: FutureBuilder<TouristListing>(
        key: ValueKey((widget.module, widget.id)),
        future: _listing,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done ||
              snapshot.hasError ||
              !snapshot.hasData) {
            return const SizedBox.shrink();
          }
          return TouristListingActionBar(listing: snapshot.data!);
        },
      ),
      body: SafeArea(
        top: false,
        child: FutureBuilder<TouristListing>(
          future: _listing,
          builder: (context, snapshot) {
            if (snapshot.connectionState != ConnectionState.done) {
              return const Center(child: CircularProgressIndicator());
            }
            if (snapshot.hasError) {
              final error = snapshot.error!;
              final unavailable =
                  error is DioException && error.response?.statusCode == 404;
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        unavailable
                            ? 'This listing is no longer available.'
                            : apiErrorMessage(error),
                        textAlign: TextAlign.center,
                      ),
                      TextButton(
                        onPressed: _refresh,
                        child: const Text('Retry'),
                      ),
                    ],
                  ),
                ),
              );
            }
            final listing = snapshot.data!;
            return RefreshIndicator(
              onRefresh: _refresh,
              child: Align(
                alignment: Alignment.topCenter,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 840),
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                    children: [
                      if (listing.photos.isNotEmpty) ...[
                        ListingPhotoGallery(
                          key: ValueKey(listing.key),
                          photos: listing.photos
                              .map((photo) => photo.url)
                              .toList(),
                        ),
                        if (listing.photos.any(
                          (photo) => photo.description.isNotEmpty,
                        ))
                          Padding(
                            padding: const EdgeInsets.only(top: 8),
                            child: Text(
                              listing.photos
                                  .where(
                                    (photo) => photo.description.isNotEmpty,
                                  )
                                  .map((photo) => photo.description)
                                  .join(' · '),
                              style: text.bodySmall,
                            ),
                          ),
                      ] else
                        ListingPhotoPlaceholder(module: listing.module),
                      const SizedBox(height: 10),
                      Text(
                        listing.moduleLabel,
                        style: text.labelMedium?.copyWith(
                          color: AppColors.forest,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(listing.name, style: text.titleLarge),
                      ListingLocation(listing: listing),
                      if (listing.types.isNotEmpty)
                        ListingCategoryTags(listing: listing),
                      if (listing.description.isNotEmpty) ...[
                        const SizedBox(height: 12),
                        ListingDescription(
                          text: listing.description,
                          html: listing.descriptionHtml,
                        ),
                      ],
                      if (listing.details.isNotEmpty) ...[
                        const SizedBox(height: 16),
                        for (final entry in listing.details.entries)
                          Container(
                            margin: const EdgeInsets.only(bottom: 6),
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: AppColors.line),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  entry.key,
                                  style: text.labelMedium?.copyWith(
                                    color: AppColors.muted,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                if (entry.key == 'Communities' &&
                                    listing.communities.isNotEmpty)
                                  ListingCommunityTags(listing: listing)
                                else
                                  Text(entry.value, style: text.bodyMedium),
                              ],
                            ),
                          ),
                      ],
                      if ((listing.email ?? '').isNotEmpty ||
                          (listing.website ?? '').isNotEmpty) ...[
                        const SizedBox(height: 16),
                        Text('Contact & links', style: text.titleSmall),
                        const SizedBox(height: 4),
                        Wrap(
                          spacing: 8,
                          runSpacing: 4,
                          children: [
                            if ((listing.email ?? '').isNotEmpty)
                              OutlinedButton.icon(
                                onPressed: () => openContentLink(
                                  context,
                                  Uri(scheme: 'mailto', path: listing.email),
                                ),
                                icon: const Icon(Icons.mail_outline, size: 16),
                                label: const Text('Email'),
                              ),
                            if (Uri.tryParse(listing.website ?? '')
                                case final Uri uri
                                when ['http', 'https'].contains(uri.scheme))
                              OutlinedButton.icon(
                                onPressed: () => openContentLink(context, uri),
                                icon: const Icon(Icons.open_in_new, size: 16),
                                label: const Text('Website'),
                              ),
                          ],
                        ),
                      ],
                      ListingTravelConnections(listing: listing),
                      if (listing.videos.isNotEmpty) ...[
                        const SizedBox(height: 16),
                        Text('Videos', style: text.titleSmall),
                        ContentPreviewVideos(urls: listing.videos),
                      ],
                      if (listing.module != 'accommodations')
                        NearbyAccommodationsSection(
                          key: ObjectKey(listing),
                          listing: listing,
                        ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

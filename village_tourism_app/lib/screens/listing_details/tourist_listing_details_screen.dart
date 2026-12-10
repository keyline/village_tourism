import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../data/tourist_catalog_repository.dart';
import '../../models/tourist_listing.dart';
import '../../navigator/app_routes.dart';
import '../../service/api_error.dart';
import '../../theme/app_theme.dart';
import '../villager_content/content_preview_media.dart';
import 'widgets/listing_photo_gallery.dart';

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
        title: const Text('Listing details'),
        leading: BackButton(
          onPressed: () => context.canPop()
              ? context.pop()
              : context.goNamed(AppRoutes.explore),
        ),
        actions: [
          IconButton(
            tooltip: 'Refresh listing',
            onPressed: _refresh,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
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
                        const SizedBox(height: 16),
                      ],
                      Text(
                        listing.moduleLabel,
                        style: text.labelMedium?.copyWith(
                          color: AppColors.forest,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(listing.name, style: text.titleLarge),
                      const SizedBox(height: 6),
                      Text(listing.location, style: text.bodySmall),
                      if (listing.types.isNotEmpty) ...[
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: [
                            for (final type in listing.types)
                              Chip(
                                label: Text(type),
                                visualDensity: VisualDensity.compact,
                              ),
                          ],
                        ),
                      ],
                      if (listing.shortDescription.isNotEmpty) ...[
                        const SizedBox(height: 12),
                        Text(listing.shortDescription, style: text.titleSmall),
                      ],
                      if (listing.description.isNotEmpty) ...[
                        const SizedBox(height: 12),
                        Text(listing.description),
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
                                Text(entry.value, style: text.bodyMedium),
                              ],
                            ),
                          ),
                      ],
                      if (listing.contactNumbers.isNotEmpty ||
                          (listing.email ?? '').isNotEmpty ||
                          (listing.website ?? '').isNotEmpty) ...[
                        const SizedBox(height: 16),
                        Text('Contact & links', style: text.titleSmall),
                        const SizedBox(height: 4),
                        Wrap(
                          spacing: 8,
                          runSpacing: 4,
                          children: [
                            for (final number in listing.contactNumbers)
                              OutlinedButton.icon(
                                onPressed: () => openContentLink(
                                  context,
                                  Uri(scheme: 'tel', path: number),
                                ),
                                icon: const Icon(
                                  Icons.phone_outlined,
                                  size: 16,
                                ),
                                label: Text(number),
                              ),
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
                      if (listing.videos.isNotEmpty) ...[
                        const SizedBox(height: 16),
                        Text('Videos', style: text.titleSmall),
                        ContentPreviewVideos(urls: listing.videos),
                      ],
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

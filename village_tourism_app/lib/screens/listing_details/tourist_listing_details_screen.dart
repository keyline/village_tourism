import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../data/tourist_catalog_repository.dart';
import '../../models/tourist_listing.dart';
import '../../navigator/app_routes.dart';
import '../../service/api_error.dart';
import '../../theme/heritage_theme.dart';
import 'widgets/tourist_listing_action_bar.dart';
import 'widgets/listing_details_content.dart';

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
    return HeritageScaffold(
      appBar: AppBar(
        flexibleSpace: const HeritageAppBarBackground(),
        actions: heritageAppBarActions(context),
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
            return ListingDetailsContent(listing: listing, onRefresh: _refresh);
          },
        ),
      ),
    );
  }
}

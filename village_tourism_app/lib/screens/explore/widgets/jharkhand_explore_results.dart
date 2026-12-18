import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../models/tourist_listing.dart';
import '../../../providers/tourist_catalog_provider.dart';
import '../../../theme/app_theme.dart';
import '../../../widgets/tourist_listing_card.dart';
import '../../../widgets/tourist_listing_preview_sheet.dart';
import 'jharkhand_empty_card.dart';

class JharkhandExploreResults extends StatelessWidget {
  const JharkhandExploreResults({super.key});

  @override
  Widget build(BuildContext context) {
    final catalog = context.watch<TouristCatalogProvider>();
    final items = catalog.items;
    final scale = (MediaQuery.sizeOf(context).width / 430).clamp(.65, 1.2);
    final duration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 300);
    return SliverPadding(
      padding: EdgeInsets.symmetric(horizontal: 20 * scale),
      sliver: SliverLayoutBuilder(
        builder: (context, constraints) {
          final columns = (constraints.crossAxisExtent / 180).floor().clamp(
            2,
            4,
          );
          final isMessage = catalog.isLoading || items.isEmpty;
          return SliverList.builder(
            itemCount: isMessage ? 1 : (items.length / columns).ceil(),
            itemBuilder: (context, row) {
              final Widget content;
              if (catalog.isLoading) {
                content = const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 24, vertical: 40),
                  child: Center(child: CircularProgressIndicator()),
                );
              } else if (items.isEmpty) {
                content = catalog.error == null
                    ? _xdEmptyState(catalog.exploreTab)
                    : _errorState(context, catalog);
              } else {
                content = Padding(
                  padding: EdgeInsets.only(bottom: 20 * scale),
                  child: IntrinsicHeight(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      spacing: 15 * scale,
                      children: [
                        for (var column = 0; column < columns; column++)
                          Expanded(
                            child: row * columns + column >= items.length
                                ? const SizedBox.shrink()
                                : Builder(
                                    builder: (context) {
                                      final listing =
                                          items[row * columns + column];
                                      return TouristListingCard(
                                        key: ValueKey(listing.key),
                                        listing: listing,
                                        onTap: () => showTouristListingPreview(
                                          context,
                                          listing,
                                        ),
                                      );
                                    },
                                  ),
                          ),
                      ],
                    ),
                  ),
                );
              }
              if (duration == Duration.zero) return content;
              return AnimatedSize(
                duration: duration,
                curve: Curves.easeOut,
                alignment: Alignment.topCenter,
                child: AnimatedSwitcher(
                  duration: duration,
                  switchInCurve: Curves.easeOut,
                  switchOutCurve: Curves.easeIn,
                  layoutBuilder: (current, previous) => Stack(
                    clipBehavior: Clip.none,
                    children: [
                      for (final outgoing in previous)
                        Positioned(
                          top: 0,
                          left: 0,
                          right: 0,
                          child: IgnorePointer(
                            child: ExcludeSemantics(child: outgoing),
                          ),
                        ),
                      ?current,
                    ],
                  ),
                  child: KeyedSubtree(
                    key: ValueKey((
                      catalog.exploreTab,
                      catalog.isLoading,
                      items.isEmpty,
                      catalog.error,
                    )),
                    child: content,
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }

  Widget _xdEmptyState(ExploreTab tab) {
    final (asset, message) = switch (tab) {
      ExploreTab.experience => (
        'tours',
        'No experiences available at the moment',
      ),
      ExploreTab.accommodation => (
        'accommodations',
        'No accommodation available at the moment',
      ),
      ExploreTab.events => ('events', 'No events available at the moment'),
    };
    return JharkhandEmptyCard(
      key: const Key('explore-empty-card'),
      imageAsset: 'assets/images/xd-jharkhand-empty-$asset.png',
      message: message,
    );
  }

  Widget _errorState(BuildContext context, TouristCatalogProvider catalog) {
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 36, 4, 36),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
              border: Border.all(color: Theme.of(context).colorScheme.primary),
            ),
            child: Icon(
              Icons.wifi_off_rounded,
              size: 36,
              color: Theme.of(context).colorScheme.primary,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            catalog.error ?? 'Could not load listings',
            textAlign: TextAlign.center,
            style: text.titleSmall,
          ),
          const SizedBox(height: 6),
          TextButton(
            style: TextButton.styleFrom(
              foregroundColor: AppColors.forTheme(context, AppColors.brown),
            ),
            onPressed: catalog.refresh,
            child: const Text('Retry'),
          ),
        ],
      ),
    );
  }
}

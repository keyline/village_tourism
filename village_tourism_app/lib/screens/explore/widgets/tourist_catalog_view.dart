import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../models/tourist_listing.dart';
import '../../../navigator/app_routes.dart';
import '../../../providers/tourist_catalog_provider.dart';
import '../../../theme/app_theme.dart';
import '../../../widgets/experience_search_field.dart';
import '../../../widgets/tourist_listing_card.dart';
import 'catalog_filters_sheet.dart';
import 'explore_brand_header.dart';
import 'explore_banners.dart';
import 'nearby_attractions_section.dart';

class TouristCatalogView extends StatefulWidget {
  const TouristCatalogView({
    this.searchPage = false,
    this.initialQuery,
    this.initialModule,
    super.key,
  });
  final bool searchPage;
  final String? initialQuery;
  final String? initialModule;
  @override
  State<TouristCatalogView> createState() => _TouristCatalogViewState();
}

class _TouristCatalogViewState extends State<TouristCatalogView> {
  late final TextEditingController _search = TextEditingController(
    text: widget.initialQuery ?? context.read<TouristCatalogProvider>().query,
  );
  Timer? _debounce;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final query = context.watch<TouristCatalogProvider>().query;
    if (!(_debounce?.isActive ?? false) && _search.text.trim() != query) {
      _search.value = TextEditingValue(
        text: query,
        selection: TextSelection.collapsed(offset: query.length),
      );
    }
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final catalog = context.read<TouristCatalogProvider>();
      if (!widget.searchPage) {
        catalog.loadAttractions();
        catalog.loadBanners();
      }
      if (widget.initialQuery != null && catalog.query != widget.initialQuery) {
        catalog.setQuery(widget.initialQuery!);
      }
      if (widget.initialModule != null &&
          catalog.module != widget.initialModule) {
        catalog.setModule(widget.initialModule);
      }
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _search.dispose();
    super.dispose();
  }

  void _queryChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), () {
      if (mounted) context.read<TouristCatalogProvider>().setQuery(value);
    });
  }

  void _submit(String value) {
    _debounce?.cancel();
    FocusManager.instance.primaryFocus?.unfocus();
    context.read<TouristCatalogProvider>().setQuery(value);
    if (!widget.searchPage) {
      context.pushNamed(AppRoutes.search, queryParameters: {'q': value});
    }
  }

  void _reset() {
    _debounce?.cancel();
    _search.clear();
    context.read<TouristCatalogProvider>().reset();
  }

  void _openFilters() {
    FocusManager.instance.primaryFocus?.unfocus();
    showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      useSafeArea: true,
      constraints: const BoxConstraints(maxWidth: 600),
      builder: (_) => CatalogFiltersSheet(onReset: _reset),
    );
  }

  @override
  Widget build(BuildContext context) {
    final catalog = context.watch<TouristCatalogProvider>();
    final directory = catalog.directory;
    final text = Theme.of(context).textTheme;
    final filterCount = [
      directory.state != null,
      directory.district != null,
      directory.village != null,
      catalog.sort != 'newest',
    ].where((active) => active).length;
    final showDiscovery =
        !widget.searchPage &&
        catalog.query.isEmpty &&
        catalog.module == null &&
        (catalog.error == null || catalog.items.isNotEmpty);
    final hasFilters =
        filterCount > 0 || catalog.module != null || catalog.query.isNotEmpty;
    final body = Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1040),
        child: RefreshIndicator(
          onRefresh: widget.searchPage
              ? catalog.refresh
              : catalog.refreshDiscovery,
          child: CustomScrollView(
            key: PageStorageKey(
              widget.searchPage ? 'catalog-search' : 'catalog-explore',
            ),
            physics: const AlwaysScrollableScrollPhysics(),
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                sliver: SliverToBoxAdapter(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (!widget.searchPage) ...[
                        const ExploreBrandHeader(),
                        const SizedBox(height: 20),
                      ],
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: ExperienceSearchField(
                              controller: _search,
                              hintText: 'Search places, crafts and more',
                              maxLength: 120,
                              onChanged: _queryChanged,
                              onSubmitted: _submit,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Badge(
                            isLabelVisible: filterCount > 0,
                            label: Text('$filterCount'),
                            backgroundColor: AppColors.forest,
                            child: IconButton.outlined(
                              tooltip: 'Filters',
                              onPressed: _openFilters,
                              style: IconButton.styleFrom(
                                minimumSize: const Size(48, 48),
                                backgroundColor: Colors.white,
                                side: const BorderSide(color: AppColors.line),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                              ),
                              icon: const Icon(Icons.tune_rounded, size: 21),
                            ),
                          ),
                        ],
                      ),
                      if (catalog.isLoading)
                        const Padding(
                          padding: EdgeInsets.only(top: 8),
                          child: LinearProgressIndicator(minHeight: 2),
                        ),
                      if (directory.state != null)
                        Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: InkWell(
                            onTap: _openFilters,
                            child: Padding(
                              padding: const EdgeInsets.symmetric(vertical: 8),
                              child: Row(
                                children: [
                                  const Icon(
                                    Icons.location_on_outlined,
                                    size: 15,
                                    color: AppColors.forest,
                                  ),
                                  const SizedBox(width: 4),
                                  Expanded(
                                    child: Text(
                                      [
                                        directory.village?.name,
                                        directory.districtRecord?.name,
                                        directory.state?.label,
                                      ].whereType<String>().join(', '),
                                      style: text.labelMedium?.copyWith(
                                        color: AppColors.forest,
                                      ),
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  const Icon(Icons.expand_more, size: 16),
                                ],
                              ),
                            ),
                          ),
                        ),
                      const SizedBox(height: 12),
                      SingleChildScrollView(
                        key: const PageStorageKey('catalog-modules'),
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          spacing: 8,
                          children: [
                            for (final entry in {
                              '': 'All',
                              ...touristListingModules,
                            }.entries)
                              ChoiceChip(
                                label: Text(entry.value),
                                showCheckmark: false,
                                selected: (catalog.module ?? '') == entry.key,
                                selectedColor: AppColors.forest,
                                backgroundColor: Colors.white,
                                labelStyle: text.labelLarge?.copyWith(
                                  color: (catalog.module ?? '') == entry.key
                                      ? Colors.white
                                      : AppColors.ink,
                                ),
                                side: BorderSide(
                                  color: (catalog.module ?? '') == entry.key
                                      ? AppColors.forest
                                      : AppColors.line,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(24),
                                ),
                                onSelected: (_) => catalog.setModule(
                                  entry.key.isEmpty ||
                                          catalog.module == entry.key
                                      ? null
                                      : entry.key,
                                ),
                              ),
                          ],
                        ),
                      ),
                      if (showDiscovery) ...[
                        const SizedBox(height: 14),
                        if (catalog.banners.isNotEmpty ||
                            catalog.isLoadingBanners ||
                            catalog.bannersError != null) ...[
                          const ExploreBanners(),
                          const SizedBox(height: 22),
                        ],
                        NearbyAttractionsSection(onChooseArea: _openFilters),
                        const SizedBox(height: 24),
                        Text('Explore experiences', style: text.titleMedium),
                        const SizedBox(height: 2),
                      ] else
                        const SizedBox(height: 8),
                      Wrap(
                        alignment: WrapAlignment.spaceBetween,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 8,
                        children: [
                          Text(
                            '${catalog.total} ${catalog.total == 1 ? 'listing' : 'listings'}',
                            style: text.titleSmall,
                          ),
                          Tooltip(
                            message: 'Browse villages',
                            child: TextButton.icon(
                              onPressed: () =>
                                  context.pushNamed(AppRoutes.villages),
                              icon: const Icon(
                                Icons.cottage_outlined,
                                size: 16,
                              ),
                              label: const Text('Villages'),
                            ),
                          ),
                          PopupMenuButton<String>(
                            tooltip: 'Sort listings',
                            initialValue: catalog.sort,
                            onSelected: catalog.setSort,
                            itemBuilder: (_) => const [
                              PopupMenuItem(
                                value: 'newest',
                                child: Text('Recently updated'),
                              ),
                              PopupMenuItem(
                                value: 'name',
                                child: Text('Name (A-Z)'),
                              ),
                            ],
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 14,
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    catalog.sort == 'name' ? 'A-Z' : 'Latest',
                                    style: text.labelMedium,
                                  ),
                                  const Icon(
                                    Icons.keyboard_arrow_down,
                                    size: 16,
                                  ),
                                ],
                              ),
                            ),
                          ),
                          if (hasFilters)
                            IconButton(
                              tooltip: 'Clear filters',
                              onPressed: _reset,
                              icon: const Icon(
                                Icons.filter_alt_off_outlined,
                                size: 20,
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              if (catalog.isLoading)
                const SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.all(40),
                    child: Center(child: CircularProgressIndicator()),
                  ),
                )
              else if (catalog.items.isEmpty)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 36, 20, 36),
                    child: Column(
                      children: [
                        Icon(
                          catalog.error == null
                              ? Icons.travel_explore
                              : Icons.wifi_off_rounded,
                          size: 36,
                          color: AppColors.forest,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          catalog.error ?? 'No listings found',
                          textAlign: TextAlign.center,
                          style: text.titleSmall,
                        ),
                        const SizedBox(height: 6),
                        if (catalog.error == null)
                          Text(
                            'Try another location or clear your filters.',
                            style: text.bodySmall,
                          ),
                        TextButton(
                          onPressed: catalog.error == null
                              ? _reset
                              : catalog.refresh,
                          child: Text(
                            catalog.error == null ? 'Clear filters' : 'Retry',
                          ),
                        ),
                      ],
                    ),
                  ),
                )
              else
                SliverPadding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  sliver: SliverLayoutBuilder(
                    builder: (context, constraints) {
                      final columns = constraints.crossAxisExtent > 750 ? 2 : 1;
                      return SliverList.builder(
                        itemCount: (catalog.items.length / columns).ceil(),
                        itemBuilder: (context, row) => Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: IntrinsicHeight(
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              spacing: 10,
                              children: [
                                for (var column = 0; column < columns; column++)
                                  Expanded(
                                    child:
                                        row * columns + column >=
                                            catalog.items.length
                                        ? const SizedBox.shrink()
                                        : TouristListingCard(
                                            key: ValueKey(
                                              catalog
                                                  .items[row * columns + column]
                                                  .key,
                                            ),
                                            listing: catalog
                                                .items[row * columns + column],
                                            onTap: () {
                                              final listing =
                                                  catalog.items[row * columns +
                                                      column];
                                              context.pushNamed(
                                                AppRoutes.touristListingDetails,
                                                pathParameters: {
                                                  'module': listing.module,
                                                  'contentId': '${listing.id}',
                                                },
                                              );
                                            },
                                          ),
                                  ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              if (catalog.items.isNotEmpty && catalog.error != null)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Text(catalog.error!, textAlign: TextAlign.center),
                  ),
                ),
              if (catalog.hasMore)
                SliverToBoxAdapter(
                  child: Center(
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: 24),
                      child: catalog.isLoadingMore
                          ? const CircularProgressIndicator()
                          : OutlinedButton(
                              onPressed: catalog.loadMore,
                              child: const Text('Load more'),
                            ),
                    ),
                  ),
                ),
              const SliverToBoxAdapter(child: SizedBox(height: 24)),
            ],
          ),
        ),
      ),
    );
    if (!widget.searchPage) return body;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Search & discover'),
        leading: BackButton(
          onPressed: () => context.canPop()
              ? context.pop()
              : context.goNamed(AppRoutes.explore),
        ),
      ),
      body: SafeArea(top: false, child: body),
    );
  }
}

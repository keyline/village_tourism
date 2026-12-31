import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';

import '../../../widgets/artwork_image.dart';

import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../models/tourist_listing.dart';
import '../../../navigator/app_routes.dart';
import '../../../providers/tourist_catalog_provider.dart';
import '../../../providers/notifications_provider.dart';
import '../../../theme/app_theme.dart';
import '../../../theme/heritage_theme.dart';
import '../../../theme/listing_icons.dart';
import '../../../widgets/experience_search_field.dart';
import '../../../widgets/app_selection_sheet.dart';
import 'catalog_filters_sheet.dart';
import 'explore_banners.dart';
import 'explore_listing_tabs.dart';
import 'jharkhand_explore_results.dart';
import '../../../widgets/tourist_listing_card.dart';
import '../../../widgets/tourist_listing_preview_sheet.dart';
import 'nearby_attractions_section.dart';
import 'nearby_listings_section.dart';

class TouristCatalogView extends StatefulWidget {
  const TouristCatalogView({
    this.searchPage = false,
    this.initialQuery,
    this.initialModule,
    this.initialCategory,
    this.initialCommunity,
    this.nearMe = false,
    super.key,
  });
  final bool searchPage;
  final String? initialQuery;
  final String? initialModule;
  final String? initialCategory;
  final String? initialCommunity;
  final bool nearMe;
  @override
  State<TouristCatalogView> createState() => _TouristCatalogViewState();
}

class _TouristCatalogViewState extends State<TouristCatalogView>
    with WidgetsBindingObserver {
  late final TextEditingController _search = TextEditingController(
    text: widget.initialQuery ?? context.read<TouristCatalogProvider>().query,
  );
  final ScrollController _modulesScroll = ScrollController();
  bool _modulesOverflow = false;
  Timer? _debounce;
  TouristCatalogProvider? _searchCatalog;
  bool _locationFlowActive = false;
  bool _retryLocationOnResume = false;

  bool get _canOfferLocationSettings =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS;

  Future<void> _useCurrentLocation({
    bool automatic = false,
    bool offerSettings = true,
  }) async {
    if (_locationFlowActive) return;
    _locationFlowActive = true;
    _retryLocationOnResume = false;
    final catalog = context.read<TouristCatalogProvider>();
    try {
      if (automatic) {
        await catalog.useCurrentLocationOnLaunch();
      } else {
        await catalog.useCurrentLocation();
      }
      if (!mounted ||
          !offerSettings ||
          !_canOfferLocationSettings ||
          !catalog.locationServicesDisabled ||
          !TickerMode.valuesOf(context).enabled ||
          ModalRoute.of(context)?.isCurrent != true) {
        return;
      }
      final openSettings = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          scrollable: true,
          title: const Text('Turn on location'),
          content: const Text(
            'Enable Location Services in Settings > Privacy & Security > Location Services. Allow SETU to use your location while using the app. You can also keep browsing your selected area.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Not now'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Open Settings'),
            ),
          ],
        ),
      );
      if (mounted && openSettings == true && catalog.locationServicesDisabled) {
        await _openLocationSettings();
      }
    } finally {
      _locationFlowActive = false;
    }
  }

  Future<void> _openLocationSettings() async {
    _retryLocationOnResume = true;
    try {
      if (await Geolocator.openLocationSettings()) return;
    } catch (_) {
      // Keep selected-area browsing available if Settings cannot be opened.
    }
    _retryLocationOnResume = false;
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Open your phone’s Settings to enable location.'),
        ),
      );
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed || !_retryLocationOnResume) return;
    _retryLocationOnResume = false;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted &&
          TickerMode.valuesOf(context).enabled &&
          ModalRoute.of(context)?.isCurrent == true &&
          context.read<TouristCatalogProvider>().locationServicesDisabled) {
        unawaited(_useCurrentLocation(offerSettings: false));
      }
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final catalog = context.watch<TouristCatalogProvider>();
    final query = catalog.query;
    if (!widget.searchPage &&
        TickerMode.valuesOf(context).enabled &&
        catalog.shouldUseCurrentLocationOnLaunch) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted ||
            !TickerMode.valuesOf(context).enabled ||
            ModalRoute.of(context)?.isCurrent != true) {
          return;
        }
        unawaited(_useCurrentLocation(automatic: true));
      });
    }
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
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final catalog = context.read<TouristCatalogProvider>();
      if (widget.searchPage) {
        _searchCatalog = catalog;
        catalog.enterSearch(
          nearMe: widget.nearMe,
          module: widget.initialModule,
        );
      }
      if (!widget.searchPage) {
        catalog.loadAttractions();
        catalog.loadNearbyListings('offerings');
        catalog.loadBanners();
      }
      if (widget.initialCommunity != null) {
        catalog.browseCommunity(
          widget.initialCommunity!,
          query: widget.initialQuery ?? '',
        );
        return;
      }
      if (widget.initialCategory != null) {
        catalog.browseCategory(
          widget.initialModule,
          widget.initialCategory!,
          query: widget.initialQuery ?? '',
        );
        return;
      }
      if (widget.searchPage && catalog.category != null) {
        catalog.clearCategory();
      }
      if (widget.searchPage && catalog.community != null) {
        catalog.clearCommunity();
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
    WidgetsBinding.instance.removeObserver(this);
    _debounce?.cancel();
    if (_searchCatalog case final catalog?) {
      scheduleMicrotask(catalog.leaveSearch);
    }
    _modulesScroll.dispose();
    _search.dispose();
    super.dispose();
  }

  void _queryChanged(String value) {
    _debounce?.cancel();
    final route = GoRouter.of(context).state.uri;
    _debounce = Timer(const Duration(milliseconds: 350), () {
      if (mounted && GoRouter.of(context).state.uri == route) {
        context.read<TouristCatalogProvider>().setQuery(value);
      }
    });
  }

  void _submit(String value) {
    _debounce?.cancel();
    FocusManager.instance.primaryFocus?.unfocus();
    context.read<TouristCatalogProvider>().setQuery(value);
    if (!widget.searchPage) {
      context.pushNamed(
        AppRoutes.search,
        queryParameters: {
          'q': value,
          if (context.read<TouristCatalogProvider>().module
              case final String module)
            'module': module,
          if (context.read<TouristCatalogProvider>().category
              case final String category)
            'category': category,
          if (context.read<TouristCatalogProvider>().community
              case final String community)
            'community': community,
        },
      );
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
      showDragHandle: false,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      constraints: const BoxConstraints(maxWidth: 600),
      builder: (_) => CatalogFiltersSheet(onReset: _reset),
    );
  }

  Future<void> _openDiscoveryLocation() async {
    final catalog = context.read<TouristCatalogProvider>();
    final directory = catalog.directory;
    final area =
        directory.village?.name ??
        directory.districtRecord?.name ??
        directory.state?.label ??
        'Choose an area';
    final choice = await showAppSelectionSheet<String>(
      context: context,
      useRootNavigator: true,
      builder: (sheetContext) => AppSelectionSheet(
        title: 'Explore by location',
        sliver: SliverList.list(
          children: [
            const Padding(
              padding: EdgeInsets.only(bottom: 12),
              child: Text('Applies to attractions, offerings and Explore.'),
            ),
            ListTile(
              key: const Key('discovery-near-me'),
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.my_location),
              title: const Text('Use my current location'),
              subtitle: const Text(
                'Find places within 50 km in the selected state',
              ),
              trailing: catalog.nearMe ? const Icon(Icons.check) : null,
              enabled: !catalog.isFindingLocation,
              onTap: () => Navigator.of(sheetContext).pop('current'),
            ),
            ListTile(
              key: const Key('discovery-selected-area'),
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.place_outlined),
              title: Text(area),
              subtitle: const Text('Browse the selected area'),
              trailing: TextButton(
                key: const Key('discovery-change-area'),
                onPressed: () => Navigator.of(sheetContext).pop('choose'),
                child: const Text('Change'),
              ),
              onTap: () => Navigator.of(sheetContext).pop('selected'),
            ),
          ],
        ),
      ),
    );
    if (!mounted) return;
    if (choice == 'current') {
      unawaited(_useCurrentLocation());
    } else if (choice == 'selected' || choice == 'choose') {
      unawaited(catalog.useSelectedArea());
      if (choice == 'choose') _openFilters();
    }
  }

  @override
  Widget build(BuildContext context) {
    final catalog = context.watch<TouristCatalogProvider>();
    final directory = catalog.directory;
    final text = Theme.of(context).textTheme;
    final isJharkhand = HeritageIdentity.of(context).usesXdDesign;
    const categoryArtworkSize = 58.0;
    const categoryArtworkScale = categoryArtworkSize / 76;
    final filterCount = [
      directory.state != null,
      directory.district != null,
      directory.village != null,
      catalog.sort != 'newest',
      catalog.category != null,
      catalog.community != null,
    ].where((active) => active).length;
    final showDiscovery =
        !widget.searchPage &&
        catalog.query.isEmpty &&
        catalog.module == null &&
        catalog.category == null &&
        catalog.community == null;
    final searchRow = Row(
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
          backgroundColor: Theme.of(context).colorScheme.primary,
          child: IconButton.outlined(
            tooltip: 'Filters',
            onPressed: _openFilters,
            style: IconButton.styleFrom(
              minimumSize: const Size(48, 48),
              backgroundColor: HeritageIdentity.of(context).searchFillColor,
              side: BorderSide(
                color: HeritageIdentity.of(context).searchBorderColor,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(24),
              ),
            ),
            icon: const Icon(Icons.tune_rounded, size: 21),
          ),
        ),
      ],
    );
    final body = Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1040),
        child: RefreshIndicator(
          onRefresh: () async {
            await Future.wait([
              widget.searchPage
                  ? catalog.refresh()
                  : catalog.refreshDiscovery(),
              context.read<NotificationsProvider>().load(refresh: true),
            ]);
          },
          child: CustomScrollView(
            key: PageStorageKey(
              widget.searchPage ? 'catalog-search' : 'catalog-explore',
            ),
            physics: const AlwaysScrollableScrollPhysics(),
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            slivers: [
              SliverToBoxAdapter(
                child: isJharkhand
                    ? Column(
                        key: const Key('catalog-search-band'),
                        children: [
                          Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 12,
                            ),
                            child: searchRow,
                          ),
                          ArtworkImage(
                            'assets/images/xd-jharkhand-search-bottom.svg',
                            width: double.infinity,
                            height: 2.46,
                            fit: BoxFit.fill,
                            excludeFromSemantics: true,
                          ),
                        ],
                      )
                    : Padding(
                        padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                        child: searchRow,
                      ),
              ),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 0),
                sliver: SliverToBoxAdapter(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (catalog.isLoading)
                        const Padding(
                          padding: EdgeInsets.only(top: 8),
                          child: LinearProgressIndicator(minHeight: 2),
                        ),
                      if (!isJharkhand && directory.state != null)
                        Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: InkWell(
                            onTap: _openFilters,
                            child: Padding(
                              padding: const EdgeInsets.symmetric(vertical: 8),
                              child: Row(
                                children: [
                                  Icon(
                                    Icons.location_on_outlined,
                                    size: 15,
                                    color: Theme.of(context)
                                        .colorScheme
                                        .primary,
                                  ),
                                  const SizedBox(width: 4),
                                  Expanded(
                                    child: Text(
                                      [
                                        directory.village?.name,
                                        directory.districtRecord?.name,
                                        directory.state?.label,
                                      ].whereType<String>().join(', '),
                                      style: text.titleMedium?.copyWith(
                                        color: Theme.of(context)
                                            .colorScheme
                                            .primary,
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
                      NotificationListener<ScrollMetricsNotification>(
                        onNotification: (notification) {
                          final overflows =
                              notification.metrics.maxScrollExtent > 1;
                          if (_modulesOverflow != overflows) {
                            setState(() => _modulesOverflow = overflows);
                          }
                          return false;
                        },
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            ScrollConfiguration(
                              behavior: ScrollConfiguration.of(context)
                                  .copyWith(scrollbars: false),
                              child: RawScrollbar(
                                key: const Key(
                                  'catalog-category-scroll-indicator',
                                ),
                                controller: _modulesScroll,
                                thumbVisibility: true,
                                trackVisibility: true,
                                thickness: 3,
                                radius: const Radius.circular(3),
                                thumbColor: Theme.of(context)
                                    .colorScheme
                                    .primary
                                    .withValues(alpha: .6),
                                trackColor: Theme.of(context)
                                    .colorScheme
                                    .primary
                                    .withValues(alpha: .12),
                                trackBorderColor: Colors.transparent,
                                child: Padding(
                                  padding: const EdgeInsets.only(bottom: 10),
                                  child: SingleChildScrollView(
                                    key: const PageStorageKey(
                                      'catalog-modules',
                                    ),
                                    controller: _modulesScroll,
                                    scrollDirection: Axis.horizontal,
                                    child: Theme(
                                      data: isJharkhand
                                          ? Theme.of(context).copyWith(
                                              canvasColor: Colors.transparent,
                                            )
                                          : Theme.of(context),
                                      child: Row(
                                        spacing: isJharkhand ? 40 : 8,
                                        children: [
                                          for (final entry in {
                                            '': 'All',
                                            ...touristListingModules,
                                          }.entries)
                                            ChoiceChip(
                                              padding: isJharkhand
                                                  ? const EdgeInsets.symmetric(
                                                      vertical: 8,
                                                    )
                                                  : null,
                                              labelPadding: isJharkhand
                                                  ? EdgeInsets.zero
                                                  : null,
                                              avatar:
                                                  isJharkhand ||
                                                      entry.key.isEmpty
                                                  ? null
                                                  : Icon(
                                                      listingModuleIcon(
                                                        entry.key,
                                                      ),
                                                      size: 17,
                                                      color:
                                                          catalog.module ==
                                                              entry.key
                                                          ? Colors.white
                                                          : Theme.of(context)
                                                                .colorScheme
                                                                .primary,
                                                    ),
                                              label: isJharkhand
                                                  ? Column(
                                                      mainAxisSize:
                                                          MainAxisSize.min,
                                                      children: [
                                                        Stack(
                                                          clipBehavior:
                                                              Clip.none,
                                                          alignment: Alignment
                                                              .bottomCenter,
                                                          children: [
                                                            ArtworkImage(
                                                              entry.key.isEmpty
                                                                  ? 'assets/images/xd-jharkhand-all.png'
                                                                  : 'assets/images/xd-jharkhand-${entry.key.replaceAll('_', '-')}.svg',
                                                              height:
                                                                  categoryArtworkSize,
                                                              width:
                                                                  categoryArtworkSize,
                                                            ),
                                                            if ((catalog.module ??
                                                                    '') ==
                                                                entry.key)
                                                              Positioned(
                                                                bottom:
                                                                    -3 *
                                                                    categoryArtworkScale,
                                                                child: Container(
                                                                  key: Key(
                                                                    'catalog-active-module-${entry.key.isEmpty ? 'all' : entry.key}',
                                                                  ),
                                                                  width:
                                                                      13 *
                                                                      categoryArtworkScale,
                                                                  height:
                                                                      13 *
                                                                      categoryArtworkScale,
                                                                  alignment:
                                                                      Alignment
                                                                          .center,
                                                                  decoration: const BoxDecoration(
                                                                    color:
                                                                        JharkhandColors
                                                                            .gold,
                                                                    shape: BoxShape
                                                                        .circle,
                                                                  ),
                                                                  child: Container(
                                                                    width:
                                                                        5 *
                                                                        categoryArtworkScale,
                                                                    height:
                                                                        5 *
                                                                        categoryArtworkScale,
                                                                    decoration: const BoxDecoration(
                                                                      color: JharkhandColors
                                                                          .background,
                                                                      shape: BoxShape
                                                                          .circle,
                                                                    ),
                                                                  ),
                                                                ),
                                                              ),
                                                          ],
                                                        ),
                                                        const SizedBox(
                                                          height: 4,
                                                        ),
                                                        Text(entry.value),
                                                      ],
                                                    )
                                                  : Text(entry.value),
                                              showCheckmark: false,
                                              selected:
                                                  (catalog.module ?? '') ==
                                                  entry.key,
                                              selectedColor: isJharkhand
                                                  ? Colors.transparent
                                                  : Theme.of(context)
                                                        .colorScheme
                                                        .primary,
                                              backgroundColor: isJharkhand
                                                  ? Colors.transparent
                                                  : Colors.white,
                                              labelStyle: text.labelLarge
                                                  ?.copyWith(
                                                    color: isJharkhand
                                                        ? JharkhandColors
                                                              .primary
                                                        : (catalog.module ??
                                                                  '') ==
                                                              entry.key
                                                        ? Colors.white
                                                        : AppColors.forTheme(
                                                            context,
                                                            AppColors.ink,
                                                          ),
                                                  ),
                                              side: BorderSide(
                                                width: isJharkhand ? 0 : 1,
                                                color: isJharkhand
                                                    ? Colors.transparent
                                                    : (catalog.module ?? '') ==
                                                          entry.key
                                                    ? Theme.of(context)
                                                          .colorScheme
                                                          .primary
                                                    : AppColors.forTheme(
                                                        context,
                                                        AppColors.line,
                                                      ),
                                              ),
                                              shape: RoundedRectangleBorder(
                                                borderRadius:
                                                    BorderRadius.circular(
                                                      isJharkhand ? 6 : 24,
                                                    ),
                                              ),
                                              onSelected: (_) =>
                                                  catalog.setModule(
                                                    entry.key.isEmpty ||
                                                            catalog.module ==
                                                                entry.key
                                                        ? null
                                                        : entry.key,
                                                  ),
                                            ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            if (_modulesOverflow)
                              Padding(
                                padding: const EdgeInsets.only(top: 4),
                                child: Text(
                                  'Swipe to browse',
                                  key: const Key('catalog-category-swipe-hint'),
                                  textAlign: TextAlign.end,
                                  style: text.labelSmall?.copyWith(
                                    color: Theme.of(context).colorScheme.primary
                                        .withValues(alpha: .7),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                      if (catalog.category case final String category)
                        Align(
                          alignment: Alignment.centerLeft,
                          child: InputChip(
                            key: const Key('catalog-category'),
                            label: Text('Category: $category'),
                            deleteButtonTooltipMessage: 'Clear category',
                            onDeleted: catalog.clearCategory,
                          ),
                        ),
                      if (catalog.community case final String community)
                        Align(
                          alignment: Alignment.centerLeft,
                          child: InputChip(
                            key: const Key('catalog-community'),
                            label: Text('Community: $community'),
                            deleteButtonTooltipMessage: 'Clear community',
                            onDeleted: catalog.clearCommunity,
                          ),
                        ),
                      if (showDiscovery) const SizedBox(height: 14),
                    ],
                  ),
                ),
              ),
              if (showDiscovery &&
                  (catalog.banners.isNotEmpty ||
                      catalog.isLoadingBanners ||
                      catalog.bannersError != null))
                SliverPadding(
                  padding: EdgeInsets.symmetric(
                    horizontal: isJharkhand ? 0 : 16,
                  ),
                  sliver: const SliverToBoxAdapter(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [ExploreBanners(), SizedBox(height: 6)],
                    ),
                  ),
                ),
              SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                sliver: SliverToBoxAdapter(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (showDiscovery) ...[
                        TextButton(
                          key: const Key('discovery-location'),
                          onPressed: _openDiscoveryLocation,
                          style: TextButton.styleFrom(
                            padding: EdgeInsets.zero,
                            minimumSize: const Size.fromHeight(44),
                          ),
                          child: Row(
                            children: [
                              const Icon(Icons.place_outlined, size: 18),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  catalog.isFindingLocation
                                      ? 'Finding your location…'
                                      : catalog.nearMe
                                      ? 'Near me · Within ${TouristCatalogProvider.nearbyRadiusKm} km'
                                      : 'Exploring ${directory.village?.name ?? directory.districtRecord?.name ?? directory.state?.label ?? 'your selected area'}',
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              const SizedBox(width: 8),
                              const Text('Change'),
                              const Icon(Icons.expand_more, size: 18),
                            ],
                          ),
                        ),
                        if (catalog.isFindingLocation)
                          Padding(
                            padding: const EdgeInsets.only(top: 4),
                            child: Text(
                              'Your location helps find experiences within 50 km in your selected state. You can still choose an area.',
                              style: text.bodySmall,
                            ),
                          ),
                        if (catalog.locationError case final message?)
                          Padding(
                            padding: const EdgeInsets.only(top: 4),
                            child: Text(message, style: text.bodySmall),
                          ),
                        if (catalog.locationServicesDisabled &&
                            _canOfferLocationSettings)
                          TextButton(
                            onPressed: _openLocationSettings,
                            child: const Text('Open Settings'),
                          ),
                        const SizedBox(height: 4),
                        NearbyAttractionsSection(onChooseArea: _openFilters),
                        const SizedBox(height: 24),
                        NearbyListingsSection(
                          module: 'offerings',
                          title: 'Local offerings',
                          onChooseArea: _openFilters,
                        ),
                        const SizedBox(height: 24),
                        Semantics(
                          header: true,
                          child: Text(
                            'Explore',
                            style: isJharkhand
                                ? text.titleLarge
                                : text.titleMedium,
                          ),
                        ),
                        if (catalog.nearMe)
                          Padding(
                            padding: const EdgeInsets.only(top: 4),
                            child: Text(
                              catalog.isExploreRegionalFallback
                                  ? 'No nearby matches · Showing ${directory.village?.name ?? directory.districtRecord?.name ?? directory.state?.label ?? 'the selected area'}'
                                  : 'Within ${TouristCatalogProvider.nearbyRadiusKm} km · In ${directory.state?.label ?? 'the selected state'}',
                              style: text.bodySmall,
                            ),
                          ),
                        const SizedBox(height: 4),
                      ] else
                        const SizedBox(height: 8),
                      if (!showDiscovery) ...[
                        if (catalog.sort == 'nearest')
                          Text(
                            'Within ${TouristCatalogProvider.nearbyRadiusKm} km · In ${catalog.directory.state?.label ?? 'selected state'}',
                            style: text.bodySmall,
                          ),
                        Text(
                          '${catalog.total} ${catalog.total == 1 ? 'listing' : 'listings'}',
                          style: text.titleSmall,
                        ),
                        const SizedBox(height: 12),
                      ],
                    ],
                  ),
                ),
              ),
              if (showDiscovery)
                SliverLayoutBuilder(
                  builder: (context, constraints) => PinnedHeaderSliver(
                    child: HeritagePaper(
                      key: const Key('explore-tabs-background'),
                      backgroundColor: constraints.scrollOffset > 0
                          ? null
                          : Colors.transparent,
                      showPattern: constraints.scrollOffset > 0,
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                        child: ExploreListingTabs(
                          selected: catalog.exploreTab,
                          totals: catalog.exploreTotals,
                          onSelected: catalog.selectExploreTab,
                        ),
                      ),
                    ),
                  ),
                ),
              if (isJharkhand && showDiscovery)
                const JharkhandExploreResults()
              else if (catalog.isLoading)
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
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: Theme.of(context).colorScheme.primary,
                            ),
                          ),
                          child: Icon(
                            catalog.error == null
                                ? Icons.travel_explore
                                : Icons.wifi_off_rounded,
                            size: 36,
                            color: Theme.of(context).colorScheme.primary,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          catalog.error ??
                              'No ${listingModuleLabel(catalog.module, plural: true).toLowerCase()} found',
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
                          style: TextButton.styleFrom(
                            foregroundColor: AppColors.forTheme(
                              context,
                              AppColors.brown,
                            ),
                          ),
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
                      final columns = (constraints.crossAxisExtent / 180)
                          .floor()
                          .clamp(2, 4);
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
                                              showTouristListingPreview(
                                                context,
                                                listing,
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
    if (!widget.searchPage) {
      return body;
    }
    return HeritageScaffold(
      appBar: AppBar(
        flexibleSpace: const HeritageAppBarBackground(),
        actions: heritageAppBarActions(context),
        title: const Text(
          'Search & discover',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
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

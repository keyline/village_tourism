import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../data/demo_listings.dart';
import '../../providers/location_provider.dart';
import '../../providers/villager_workspace_provider.dart';
import '../../models/listing.dart';
import '../../navigator/app_routes.dart';
import '../../widgets/discovery_empty_state.dart';
import '../../widgets/discovery_results_header.dart';
import '../../widgets/listing_grid.dart';
import '../../widgets/listing_preview_sheet.dart';
import '../../widgets/listing_sort_button.dart';
import '../../widgets/listing_type_filter.dart';
import '../../widgets/location_selection.dart';
import 'widgets/explore_footer.dart';
import 'widgets/explore_header.dart';

class ExploreScreen extends StatefulWidget {
  const ExploreScreen({super.key});

  @override
  State<ExploreScreen> createState() => _ExploreScreenState();
}

class _ExploreScreenState extends State<ExploreScreen> {
  final _searchController = TextEditingController();
  ListingType? _type;
  bool _nearestFirst = false;
  String? _stateId;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final stateId = context.watch<LocationProvider>().state.id;
    if (_stateId != null && _stateId != stateId) {
      _searchController.clear();
      _nearestFirst = false;
    }
    _stateId = stateId;
  }

  void _openSearch() {
    FocusManager.instance.primaryFocus?.unfocus();
    context.pushNamed(
      AppRoutes.search,
      queryParameters: {
        if (_searchController.text.trim().isNotEmpty)
          AppRoutes.searchQueryParameter: _searchController.text.trim(),
        if (_type != null) AppRoutes.listingTypeQueryParameter: _type!.name,
        if (_nearestFirst) AppRoutes.sortQueryParameter: AppRoutes.nearestSort,
      },
    );
  }

  Future<void> _browseVillages() async {
    FocusManager.instance.primaryFocus?.unfocus();
    final villageId = await context.pushNamed<String>(AppRoutes.villages);
    if (!mounted || villageId == null) return;
    context.pushNamed(AppRoutes.search);
  }

  void _clearFilters() {
    FocusManager.instance.primaryFocus?.unfocus();
    _searchController.clear();
    context.read<LocationProvider>().selectVillage(null);
    setState(() {
      _type = null;
      _nearestFirst = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final location = context.watch<LocationProvider>();
    final state = location.state;
    final village = location.village;
    final listings = filterListings(
      source: context.watch<VillagerWorkspaceProvider>().publicListings,
      query: _searchController.text,
      state: state,
      village: village,
      type: _type,
      nearestFirst: _nearestFirst,
    );
    final isFiltered =
        _searchController.text.trim().isNotEmpty ||
        village != null ||
        _type != null;

    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1040),
        child: CustomScrollView(
          key: const PageStorageKey('explore-scroll'),
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
              sliver: SliverToBoxAdapter(
                child: ExploreHeader(
                  state: state,
                  village: village,
                  searchController: _searchController,
                  onSearchChanged: (_) => setState(() {}),
                  onChooseState: () => chooseTourismState(context),
                  onChooseVillage: () => chooseTourismVillage(context),
                  onOpenResults: _openSearch,
                  onBrowseVillages: _browseVillages,
                ),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              sliver: SliverToBoxAdapter(
                child: ListingTypeFilter(
                  selectedType: _type,
                  onChanged: (type) => setState(() => _type = type),
                ),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 0),
              sliver: SliverToBoxAdapter(
                child: DiscoveryResultsHeader(
                  isFiltered: isFiltered,
                  nearestFirst: _nearestFirst,
                  resultCount: listings.length,
                  onReset: _clearFilters,
                ),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              sliver: SliverToBoxAdapter(
                child: ListingSortButton(
                  nearestFirst: _nearestFirst,
                  onToggleSort: () =>
                      setState(() => _nearestFirst = !_nearestFirst),
                ),
              ),
            ),
            if (listings.isEmpty)
              SliverToBoxAdapter(
                child: DiscoveryEmptyState(
                  stateLabel: state.label,
                  onReset: _clearFilters,
                ),
              )
            else
              ListingGrid(
                listings: listings,
                onListingTap: (listing) => showListingPreview(context, listing),
              ),
            const SliverPadding(
              padding: EdgeInsets.fromLTRB(20, 18, 20, 32),
              sliver: SliverToBoxAdapter(child: ExploreFooter()),
            ),
          ],
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../data/demo_listings.dart';
import '../../providers/location_provider.dart';
import '../../providers/villager_workspace_provider.dart';
import '../../models/listing.dart';
import '../../navigator/app_routes.dart';
import '../../theme/app_theme.dart';
import 'widgets/category_filter_sheet.dart';
import 'widgets/search_header.dart';
import 'widgets/search_results.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({
    this.initialQuery = '',
    this.initialType,
    this.initialNearestFirst = false,
    super.key,
  });

  final String initialQuery;
  final ListingType? initialType;
  final bool initialNearestFirst;

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  late final _searchController = TextEditingController(
    text: widget.initialQuery,
  );
  late ListingType? _type = widget.initialType;
  String? _category;
  String? _stateId;
  late bool _nearestFirst = widget.initialNearestFirst;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final stateId = context.watch<LocationProvider>().state.id;
    if (_stateId != null && _stateId != stateId) {
      _searchController.clear();
      _category = null;
      _nearestFirst = false;
    }
    _stateId = stateId;
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _chooseCategory() async {
    FocusManager.instance.primaryFocus?.unfocus();
    final state = context.read<LocationProvider>().state;
    final selection = await showModalBottomSheet<String>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      useSafeArea: true,
      constraints: const BoxConstraints(maxWidth: 600),
      builder: (context) => CategoryFilterSheet(
        categories: listingCategories(
          state: state,
          type: _type,
          source: context.watch<VillagerWorkspaceProvider>().publicListings,
        ),
        selectedCategory: _category,
      ),
    );
    if (!mounted || selection == null || state.id != _stateId) return;
    setState(() => _category = selection.isEmpty ? null : selection);
  }

  void _reset() {
    FocusManager.instance.primaryFocus?.unfocus();
    context.read<LocationProvider>().selectVillage(null);
    setState(() {
      _searchController.clear();
      _type = null;
      _category = null;
      _nearestFirst = false;
    });
  }

  Future<void> _browseVillages() async {
    FocusManager.instance.primaryFocus?.unfocus();
    final villageId = await context.pushNamed<String>(AppRoutes.villages);
    if (!mounted || villageId == null) return;
    setState(() {
      _searchController.clear();
      _type = null;
      _category = null;
      _nearestFirst = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final location = context.watch<LocationProvider>();
    final listings = filterListings(
      source: context.watch<VillagerWorkspaceProvider>().publicListings,
      query: _searchController.text,
      state: location.state,
      village: location.village,
      type: _type,
      category: _category,
      nearestFirst: _nearestFirst,
    );
    final isFiltered =
        _searchController.text.trim().isNotEmpty ||
        location.village != null ||
        _type != null ||
        _category != null ||
        _nearestFirst;
    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppColors.background,
        surfaceTintColor: Colors.transparent,
        scrolledUnderElevation: 0,
        title: Text(
          'Search & discover',
          style: Theme.of(context).textTheme.titleSmall,
        ),
        leading: IconButton(
          tooltip: 'Back',
          icon: const Icon(Icons.arrow_back_rounded, size: 21),
          onPressed: () => context.canPop()
              ? context.pop()
              : context.goNamed(AppRoutes.explore),
        ),
        actions: [
          IconButton(
            tooltip: 'Browse villages',
            onPressed: _browseVillages,
            icon: const Icon(Icons.cottage_outlined, size: 21),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(
        top: false,
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1040),
            child: CustomScrollView(
              key: const PageStorageKey('search-scroll'),
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              slivers: [
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
                  sliver: SliverToBoxAdapter(
                    child: SearchHeader(
                      controller: _searchController,
                      selectedType: _type,
                      category: _category,
                      nearestFirst: _nearestFirst,
                      onQueryChanged: (_) => setState(() {}),
                      onTypeChanged: (type) => setState(() {
                        _type = type;
                        _category = null;
                      }),
                      onChooseCategory: _chooseCategory,
                      onClearCategory: () => setState(() => _category = null),
                      onToggleSort: () =>
                          setState(() => _nearestFirst = !_nearestFirst),
                    ),
                  ),
                ),
                SearchResults(
                  listings: listings,
                  isFiltered: isFiltered,
                  stateLabel: location.state.label,
                  onReset: _reset,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

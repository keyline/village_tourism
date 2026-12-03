import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../data/demo_locations.dart';
import '../../providers/location_provider.dart';
import '../../navigator/app_routes.dart';
import '../../theme/app_theme.dart';
import '../../widgets/experience_search_field.dart';
import '../../widgets/location_selection.dart';
import 'widgets/village_card.dart';

class VillagesScreen extends StatefulWidget {
  const VillagesScreen({super.key});

  @override
  State<VillagesScreen> createState() => _VillagesScreenState();
}

class _VillagesScreenState extends State<VillagesScreen> {
  final _searchController = TextEditingController();
  String? _stateId;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final stateId = context.watch<LocationProvider>().state.id;
    if (_stateId != null && _stateId != stateId) _searchController.clear();
    _stateId = stateId;
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final location = context.watch<LocationProvider>();
    final text = Theme.of(context).textTheme;
    final keyword = _searchController.text.trim().toLowerCase();
    final villages = villagesForState(location.state.id)
        .where((village) => village.name.toLowerCase().contains(keyword))
        .toList(growable: false);
    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppColors.background,
        surfaceTintColor: Colors.transparent,
        scrolledUnderElevation: 0,
        title: Text('Discover villages', style: text.titleSmall),
        leading: IconButton(
          tooltip: 'Back',
          icon: const Icon(Icons.arrow_back_rounded, size: 21),
          onPressed: () => context.canPop()
              ? context.pop()
              : context.goNamed(AppRoutes.explore),
        ),
      ),
      body: SafeArea(
        top: false,
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 840),
            child: CustomScrollView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              slivers: [
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
                  sliver: SliverToBoxAdapter(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        TextButton.icon(
                          onPressed: () => chooseTourismState(context),
                          icon: const Icon(Icons.place_outlined, size: 17),
                          label: Text('${location.state.label} ▾'),
                          style: TextButton.styleFrom(
                            padding: EdgeInsets.zero,
                            minimumSize: const Size(48, 48),
                          ),
                        ),
                        Text(
                          'Small places. New connections.',
                          style: text.titleMedium,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Choose a village to explore its local experiences.',
                          style: text.bodySmall,
                        ),
                        const SizedBox(height: 12),
                        ExperienceSearchField(
                          controller: _searchController,
                          hintText:
                              'Search villages in ${location.state.label}…',
                          onChanged: (_) => setState(() {}),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          '${villages.length} ${villages.length == 1 ? 'village' : 'villages'} in ${location.state.label}',
                          style: text.bodySmall,
                        ),
                      ],
                    ),
                  ),
                ),
                if (villages.isEmpty)
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        children: [
                          const Icon(
                            Icons.cottage_outlined,
                            size: 32,
                            color: AppColors.forest,
                          ),
                          const SizedBox(height: 10),
                          Text('No villages found', style: text.titleSmall),
                          const SizedBox(height: 4),
                          Text(
                            'Try another name in ${location.state.label}.',
                            style: text.bodySmall,
                          ),
                          TextButton(
                            onPressed: () =>
                                setState(() => _searchController.clear()),
                            child: const Text('Clear search'),
                          ),
                        ],
                      ),
                    ),
                  )
                else
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                    sliver: SliverList.builder(
                      itemCount: villages.length,
                      itemBuilder: (context, index) => Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: VillageCard(
                          village: villages[index],
                          selected: location.village?.id == villages[index].id,
                          onTap: () {
                            FocusManager.instance.primaryFocus?.unfocus();
                            location.selectVillage(villages[index].id);
                            if (context.canPop()) {
                              context.pop(villages[index].id);
                            } else {
                              context.goNamed(AppRoutes.search);
                            }
                          },
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

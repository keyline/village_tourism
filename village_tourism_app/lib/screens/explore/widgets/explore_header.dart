import 'package:flutter/material.dart';

import '../../../models/tourism_state.dart';
import '../../../models/village.dart';
import 'explore_brand_header.dart';
import '../../../widgets/experience_search_field.dart';
import '../../../widgets/location_bar.dart';
import 'nearby_attractions_section.dart';
import 'village_hero.dart';

class ExploreHeader extends StatelessWidget {
  const ExploreHeader({
    required this.state,
    required this.village,
    required this.searchController,
    required this.onSearchChanged,
    required this.onChooseState,
    required this.onChooseVillage,
    required this.onOpenResults,
    required this.onBrowseVillages,
    super.key,
  });

  final TourismState state;
  final Village? village;
  final TextEditingController searchController;
  final ValueChanged<String> onSearchChanged;
  final VoidCallback onChooseState;
  final VoidCallback onChooseVillage;
  final VoidCallback onOpenResults;
  final VoidCallback onBrowseVillages;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const ExploreBrandHeader(),
        const SizedBox(height: 20),
        LocationBar(
          state: state,
          village: village,
          onChooseState: onChooseState,
          onChooseVillage: onChooseVillage,
        ),
        const SizedBox(height: 14),
        ExperienceSearchField(
          controller: searchController,
          hintText: 'Search ${state.label} experiences…',
          onChanged: onSearchChanged,
          onSubmitted: (_) => onOpenResults(),
          onOpenResults: onOpenResults,
        ),
        const SizedBox(height: 20),
        SizedBox(
          width: double.infinity,
          child: VillageHero(state: state, onExplore: onBrowseVillages),
        ),
        const SizedBox(height: 22),
        NearbyAttractionsSection(state: state, village: village),
        const SizedBox(height: 24),
        Text('Find your kind of escape', style: text.titleMedium),
        const SizedBox(height: 4),
        Text(
          'Local experiences, a little closer to the roots.',
          style: text.bodySmall,
        ),
        const SizedBox(height: 12),
      ],
    );
  }
}

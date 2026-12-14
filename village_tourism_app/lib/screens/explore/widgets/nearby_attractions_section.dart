import 'package:flutter/material.dart';

import 'nearby_listings_section.dart';

class NearbyAttractionsSection extends StatelessWidget {
  const NearbyAttractionsSection({required this.onChooseArea, super.key});

  final VoidCallback onChooseArea;

  @override
  Widget build(BuildContext context) => NearbyListingsSection(
    module: 'attractions',
    title: 'Nearby attractions',
    onChooseArea: onChooseArea,
  );
}

import 'package:flutter/material.dart';

import '../../models/listing.dart';
import '../explore/widgets/tourist_catalog_view.dart';

class SearchScreen extends StatelessWidget {
  const SearchScreen({
    this.initialQuery = '',
    this.initialType,
    this.initialNearestFirst = false,
    this.initialModule,
    this.initialCategory,
    this.initialCommunity,
    this.nearMe = false,
    super.key,
  });

  final String initialQuery;
  final ListingType? initialType;
  final bool initialNearestFirst;
  final String? initialModule;
  final String? initialCategory;
  final String? initialCommunity;
  final bool nearMe;

  @override
  Widget build(BuildContext context) => TouristCatalogView(
    searchPage: true,
    initialQuery: initialQuery,
    initialModule: initialModule,
    initialCategory: initialCategory,
    initialCommunity: initialCommunity,
    nearMe: nearMe,
  );
}

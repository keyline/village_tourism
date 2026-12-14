import 'package:flutter/material.dart';

IconData listingModuleIcon(String module) => switch (module) {
  'tours' => Icons.map_outlined,
  'attractions' => Icons.account_balance_outlined,
  'events' => Icons.calendar_month_outlined,
  'accommodations' => Icons.bed_outlined,
  'offerings' => Icons.explore_outlined,
  'local-businesses' => Icons.storefront_outlined,
  _ => Icons.category_outlined,
};

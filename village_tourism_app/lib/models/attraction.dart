import 'package:flutter/foundation.dart';

import 'tourism_state.dart';
import 'village.dart';

@immutable
class Attraction {
  const Attraction({
    required this.id,
    required this.name,
    required this.category,
    required this.place,
    required this.state,
    required this.villages,
    required this.image,
    required this.description,
    required this.highlights,
  });

  final String id;
  final String name;
  final String category;
  final String place;
  final TourismState state;
  final List<Village> villages;
  final String image;
  final String description;
  final List<String> highlights;
}

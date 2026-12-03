import 'package:flutter/foundation.dart';

import 'tourism_state.dart';

@immutable
class Village {
  const Village({
    required this.id,
    required this.name,
    required this.state,
    required this.image,
    required this.description,
  });

  final String id;
  final String name;
  final TourismState state;
  final String image;
  final String description;
}

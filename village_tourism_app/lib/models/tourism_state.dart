import 'package:flutter/foundation.dart';

@immutable
class TourismState {
  const TourismState({
    required this.id,
    required this.label,
    required this.image,
  });

  final String id;
  final String label;
  final String image;
}

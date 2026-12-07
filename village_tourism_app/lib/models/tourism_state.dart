import 'package:flutter/foundation.dart';

@immutable
class TourismState {
  const TourismState({
    required this.id,
    required this.label,
    required this.image,
    this.databaseId,
  });

  factory TourismState.fromJson(Map<String, dynamic> json) {
    if (json case {'id': final String id, 'name': final String name}
        when id.isNotEmpty && name.isNotEmpty) {
      return TourismState(
        id: id,
        databaseId: json['state_id'] as int?,
        label: name,
        image: 'assets/images/village.jpg',
      );
    }
    throw const FormatException('Invalid state.');
  }

  final int? databaseId;
  final String id;
  final String label;
  final String image;
}

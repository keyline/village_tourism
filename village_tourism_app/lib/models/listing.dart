import 'package:flutter/material.dart';

import 'tourism_state.dart';
import 'village.dart';

enum ListingType {
  event('Events', Icons.festival_outlined),
  product('Products', Icons.shopping_bag_outlined),
  service('Services', Icons.music_note_outlined),
  accommodation('Accommodation', Icons.cottage_outlined);

  const ListingType(this.label, this.icon);

  final String label;
  final IconData icon;
}

@immutable
class Listing {
  const Listing({
    required this.id,
    required this.title,
    required this.type,
    required this.category,
    required this.village,
    required this.image,
    required this.price,
    required this.priceUnit,
    required this.host,
    required this.description,
    required this.distanceKm,
    this.categoryId,
    this.additionalImages = const [],
    this.hostDescription = '',
    this.eventDate,
    this.eventEndDate,
    this.eventVenue = '',
  });

  final String id;
  final String title;
  final ListingType type;
  final String category;
  final int? categoryId;
  final Village village;
  TourismState get state => village.state;
  final String image;
  final List<String> additionalImages;
  List<String> get photos => [image, ...additionalImages];
  final int price;
  final String priceUnit;
  final String host;
  final String hostDescription;
  final String description;
  final double distanceKm;
  final DateTime? eventDate;
  final DateTime? eventEndDate;
  final String eventVenue;
}

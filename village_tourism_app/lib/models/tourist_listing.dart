import 'package:flutter/foundation.dart';

const touristListingModules = {
  'tours': 'Tours',
  'attractions': 'Attractions',
  'events': 'Events',
  'accommodations': 'Stays',
  'offerings': 'Offerings',
  'local-businesses': 'Local businesses',
};

@immutable
class TouristListingPhoto {
  const TouristListingPhoto({
    required this.url,
    required this.thumbnailUrl,
    this.description = '',
  });
  final String url;
  final String thumbnailUrl;
  final String description;
}

@immutable
class TouristListing {
  const TouristListing({
    required this.id,
    required this.module,
    required this.name,
    this.shortDescription = '',
    this.description = '',
    this.state = '',
    this.district = '',
    this.villages = const [],
    this.types = const [],
    this.details = const {},
    this.photos = const [],
    this.videos = const [],
    this.contactNumbers = const [],
    this.email,
    this.website,
  });

  factory TouristListing.fromJson(Map<String, dynamic> json, Uri apiBase) {
    final id = json['id'] as int;
    final module = json['module'] as String;
    final name = json['name'] as String;
    if (id <= 0 || !touristListingModules.containsKey(module) || name.isEmpty) {
      throw const FormatException('Invalid listing.');
    }
    String imageUrl(dynamic value) {
      final uri = apiBase.resolve(value as String);
      if (uri.origin != apiBase.origin) {
        throw const FormatException('Invalid listing photo URL.');
      }
      return uri.toString();
    }

    return TouristListing(
      id: id,
      module: module,
      name: name,
      shortDescription: json['short_description'] as String? ?? '',
      description: json['description'] as String? ?? '',
      state: (json['state'] as Map)['name'] as String,
      district: (json['district'] as Map)['name'] as String,
      villages: List.unmodifiable(
        (json['villages'] as List).map((row) => (row as Map)['name'] as String),
      ),
      types: List<String>.unmodifiable(json['types'] as List),
      details: Map<String, String>.unmodifiable(json['details'] as Map),
      photos: List.unmodifiable(
        (json['photos'] as List).map(
          (row) => TouristListingPhoto(
            url: imageUrl((row as Map)['url']),
            thumbnailUrl: imageUrl(row['thumbnail_url']),
            description: row['description'] as String? ?? '',
          ),
        ),
      ),
      videos: List<String>.unmodifiable(json['youtube_video_urls'] as List),
      contactNumbers: List<String>.unmodifiable(
        json['contact_numbers'] as List,
      ),
      email: json['email'] as String?,
      website: json['website'] as String?,
    );
  }

  final int id;
  final String module;
  String get key => '$module:$id';
  String get moduleLabel => touristListingModules[module]!;
  final String name;
  final String shortDescription;
  final String description;
  final String state;
  final String district;
  final List<String> villages;
  String get location => [
    ...villages,
    district,
    state,
  ].where((value) => value.isNotEmpty).toSet().join(', ');
  final List<String> types;
  final Map<String, String> details;
  final List<TouristListingPhoto> photos;
  final List<String> videos;
  final List<String> contactNumbers;
  final String? email;
  final String? website;
}

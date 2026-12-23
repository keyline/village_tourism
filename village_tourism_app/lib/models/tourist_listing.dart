import 'package:flutter/foundation.dart';

import 'listing_map_location.dart';

const touristListingModules = {
  'tours': 'Tours',
  'attractions': 'Attractions',
  'events': 'Events',
  'accommodations': 'Accommodation',
  'offerings': 'Offerings',
  'local-businesses': 'Local businesses',
};

String listingModuleLabel(String? module, {bool plural = false}) {
  if (plural) {
    return module == 'accommodations'
        ? 'Accommodations'
        : touristListingModules[module] ?? 'Listings';
  }
  return switch (module) {
    'tours' => 'Tour',
    'attractions' => 'Attraction',
    'events' => 'Event',
    'accommodations' => 'Accommodation',
    'offerings' => 'Offering',
    'local-businesses' => 'Local Business',
    _ => 'Listing',
  };
}

enum ExploreTab {
  experience('Explore Experience'),
  accommodation('Explore Accommodation'),
  events('Explore Events');

  const ExploreTab(this.label);
  final String label;
}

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
class VillageTravelConnections {
  const VillageTravelConnections({
    required this.village,
    this.railStations = const [],
    this.airports = const [],
  });

  final String village;
  final List<String> railStations;
  final List<String> airports;
  bool get isNotEmpty => railStations.isNotEmpty || airports.isNotEmpty;
}

@immutable
class TouristListing {
  const TouristListing({
    required this.id,
    required this.module,
    required this.name,
    this.shortDescription = '',
    this.description = '',
    this.descriptionHtml = '',
    this.state = '',
    this.district = '',
    this.stateId,
    this.districtId,
    this.latitude,
    this.longitude,
    this.distanceKm,
    this.villages = const [],
    this.mapLocations = const [],
    this.travelConnections = const [],
    this.types = const [],
    this.communities = const [],
    this.details = const {},
    this.photos = const [],
    this.videos = const [],
    this.contactNumbers = const [],
    this.email,
    this.website,
    this.canEnquire = false,
    this.enquiryHandledBySetu = false,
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
      descriptionHtml: json['description_html'] as String? ?? '',
      state: (json['state'] as Map)['name'] as String,
      district: (json['district'] as Map)['name'] as String,
      stateId: (json['state'] as Map)['id'] as int?,
      districtId: (json['district'] as Map)['id'] as int?,
      latitude: double.tryParse(json['latitude']?.toString() ?? ''),
      longitude: double.tryParse(json['longitude']?.toString() ?? ''),
      distanceKm: switch (double.tryParse(
        json['distance_km']?.toString() ?? '',
      )) {
        final double distance when distance.isFinite && distance >= 0 =>
          distance,
        _ => null,
      },
      villages: List.unmodifiable(
        (json['villages'] as List).map((row) => (row as Map)['name'] as String),
      ),
      mapLocations: List.unmodifiable(
        (json['villages'] as List).map(
          (row) => ListingMapLocation.fromJson({
            'district': (json['district'] as Map)['name'],
            'state': (json['state'] as Map)['name'],
            ...Map<String, dynamic>.from(row as Map),
          }),
        ),
      ),
      travelConnections: List.unmodifiable(
        (json['villages'] as List)
            .map(
              (row) => VillageTravelConnections(
                village: (row as Map)['name'] as String,
                railStations: List<String>.unmodifiable(
                  row['rail_stations'] as List? ?? const [],
                ),
                airports: List<String>.unmodifiable(
                  row['airports'] as List? ?? const [],
                ),
              ),
            )
            .where((connection) => connection.isNotEmpty),
      ),
      types: List<String>.unmodifiable(json['types'] as List),
      communities: List<String>.unmodifiable(
        json['communities'] as List? ?? const [],
      ),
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
      canEnquire: json['can_enquire'] as bool? ?? false,
      enquiryHandledBySetu: json['enquiry_handler'] == 'setu',
    );
  }

  final int id;
  final String module;
  String get key => '$module:$id';
  String get moduleLabel => touristListingModules[module]!;
  final String name;
  final String shortDescription;
  final String description;
  final String descriptionHtml;
  final String state;
  final String district;
  final int? stateId;
  final int? districtId;
  final double? latitude;
  final double? longitude;
  final double? distanceKm;
  final List<String> villages;
  final List<ListingMapLocation> mapLocations;
  final List<VillageTravelConnections> travelConnections;
  List<ListingMapLocation> get locationsForMap {
    final lat = latitude;
    final lng = longitude;
    if (lat != null &&
        lng != null &&
        lat.isFinite &&
        lng.isFinite &&
        lat >= -90 &&
        lat <= 90 &&
        lng >= -180 &&
        lng <= 180) {
      return [
        ListingMapLocation(
          name: name,
          district: district,
          state: state,
          latitude: lat,
          longitude: lng,
        ),
      ];
    }
    return villageLocations;
  }

  List<ListingMapLocation> get villageLocations {
    if (mapLocations.isNotEmpty) {
      return mapLocations.where((place) => place.label.isNotEmpty).toList();
    }
    final names = villages.where((name) => name.trim().isNotEmpty).toSet();
    if (names.isNotEmpty) {
      return names
          .map(
            (name) => ListingMapLocation(
              name: name,
              district: district,
              state: state,
            ),
          )
          .toList();
    }
    final area = ListingMapLocation(
      name: details['Taluka/Block'] ?? '',
      district: district,
      state: state,
    );
    return area.label.isEmpty ? const [] : [area];
  }

  String get location => [
    ...villages,
    district,
    state,
  ].where((value) => value.isNotEmpty).toSet().join(', ');
  final List<String> types;
  final List<String> communities;
  final Map<String, String> details;
  final List<TouristListingPhoto> photos;
  final List<String> videos;
  final List<String> contactNumbers;
  final String? email;
  final String? website;
  final bool canEnquire;
  final bool enquiryHandledBySetu;
}

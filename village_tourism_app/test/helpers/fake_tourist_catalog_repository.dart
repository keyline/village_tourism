import 'package:dio/dio.dart';
import 'package:setu/data/tourist_catalog_repository.dart';
import 'package:setu/models/app_banner.dart';
import 'package:setu/models/tourist_listing.dart';

const bannerFixtures = [
  AppBanner(
    id: 1,
    version: 1,
    imageUrl: 'assets/images/village.jpg',
    eyebrow: 'CLOSER TO THE ROOTS',
    title: 'Small villages.\nBig discoveries.',
    tagline: 'Slow down. Discover a different side of travel.',
    buttonText: 'Discover villages',
    destination: 'villages',
  ),
  AppBanner(
    id: 2,
    version: 1,
    imageUrl: 'assets/images/craft.jpg',
    eyebrow: 'MADE BY HAND',
    title: 'Local makers.\nLasting memories.',
    tagline: 'Explore crafts and skills shared by local people.',
    buttonText: 'Explore local offerings',
    destination: 'offerings',
  ),
];

const catalogFixtures = [
  TouristListing(
    id: 1,
    module: 'tours',
    name: 'Kotpad Craft Trail',
    state: 'Odisha',
    district: 'Koraput',
    villages: ['Dasmantpur'],
    types: ['Cultural', 'Craft'],
    shortDescription: 'Meet community artisans',
    description: 'Explore weaving traditions and natural dyes.',
    details: {'Communities': 'Local artisans'},
  ),
  TouristListing(
    id: 1,
    module: 'attractions',
    name: 'Heritage hill',
    state: 'Odisha',
    district: 'Koraput',
    villages: ['Dasmantpur'],
    types: ['Natural Heritage'],
    description: 'A village heritage landscape.',
  ),
  TouristListing(
    id: 1,
    module: 'events',
    name: 'Village craft festival',
    state: 'Odisha',
    district: 'Koraput',
    villages: ['Jeypore'],
    types: ['Festival'],
    details: {'When': '01 Feb 2027 – 02 Feb 2027'},
    contactNumbers: ['9876543210'],
    email: 'public@example.test',
  ),
  TouristListing(
    id: 1,
    module: 'accommodations',
    name: 'Community Homestay',
    state: 'Odisha',
    district: 'Koraput',
    types: ['Homestay'],
    details: {'Taluka/Block': 'Jeypore'},
    contactNumbers: ['9876543210'],
  ),
  TouristListing(
    id: 1,
    module: 'offerings',
    name: 'Handloom workshop',
    state: 'Odisha',
    district: 'Koraput',
    villages: ['Jeypore'],
    types: ['Handloom'],
    details: {'Location details': 'Community centre'},
  ),
  TouristListing(
    id: 1,
    module: 'local-businesses',
    name: 'Sabai craft',
    state: 'Odisha',
    district: 'Koraput',
    villages: ['Dasmantpur'],
    types: ['Basketry'],
    description: 'Handwoven baskets made locally.',
    details: {
      'Product categories': 'Baskets',
      'Contact person': 'Padmini Naik',
    },
    website: 'https://example.test/crafts',
  ),
];

class FakeTouristCatalogRepository extends TouristCatalogRepository {
  FakeTouristCatalogRepository({
    List<TouristListing> listings = catalogFixtures,
  }) : listings = List.of(listings);
  List<TouristListing> listings;
  final calls = <Map<String, dynamic>>[];
  Future<TouristCatalogPage> Function(Map<String, dynamic>, int)? loader;
  Future<TouristListing> Function(String, int)? detailLoader;
  List<AppBanner> banners = bannerFixtures;
  int bannerCalls = 0;
  final bannerStateIds = <int?>[];
  Future<List<AppBanner>> Function()? bannerLoader;

  @override
  Future<List<AppBanner>> fetchBanners({int? stateId}) async {
    bannerCalls++;
    bannerStateIds.add(stateId);
    return bannerLoader != null ? await bannerLoader!() : banners;
  }

  int pageSize = 20;

  @override
  Future<TouristCatalogPage> fetchListings({
    Map<String, dynamic> filters = const {},
    int page = 1,
  }) async {
    calls.add({...filters, 'page': page});
    if (loader != null) return loader!(filters, page);
    final query = (filters['q'] as String? ?? '').trim().toLowerCase();
    final matches = listings.where((listing) {
      const tabModules = {
        'experience': ['tours', 'local-businesses'],
        'accommodation': ['accommodations'],
        'events': ['events'],
      };
      if (filters['module'] == null &&
          filters['explore_tab'] != null &&
          !tabModules[filters['explore_tab']]!.contains(listing.module)) {
        return false;
      }
      if (filters['module'] == null &&
          listing.module == filters['exclude_module']) {
        return false;
      }
      if (filters['module'] != null && listing.module != filters['module']) {
        return false;
      }
      if (filters['state_id'] != null &&
          filters['state_id'].toString() != '21') {
        return false;
      }
      if (filters['district_id'] != null &&
          filters['district_id'].toString() != '42') {
        return false;
      }
      if (filters['village_id'] != null) {
        final name = filters['village_id'].toString() == '41'
            ? 'Dasmantpur'
            : 'Jeypore';
        if (!listing.villages.contains(name)) return false;
      }
      if (filters['category'] != null &&
          !listing.types.contains(filters['category'])) {
        return false;
      }
      if (filters['community'] != null &&
          !listing.communities.contains(filters['community'])) {
        return false;
      }
      final text = [
        listing.name,
        listing.description,
        listing.shortDescription,
        listing.location,
        ...listing.types,
        ...listing.details.values,
      ].join(' ').toLowerCase();
      return query.split(RegExp(r'\s+')).every(text.contains);
    }).toList();
    if (filters['sort'] == 'name') {
      matches.sort((a, b) => a.name.compareTo(b.name));
    }
    return (
      items: matches.skip((page - 1) * pageSize).take(pageSize).toList(),
      page: page,
      lastPage: (matches.length / pageSize).ceil().clamp(1, 1000),
      total: matches.length,
    );
  }

  @override
  Future<TouristListing> fetchListing(String module, int id) async {
    if (detailLoader != null) return detailLoader!(module, id);
    final listing = listings
        .where((item) => item.module == module && item.id == id)
        .firstOrNull;
    if (listing != null) return listing;
    throw DioException(
      requestOptions: RequestOptions(),
      response: Response(requestOptions: RequestOptions(), statusCode: 404),
    );
  }
}

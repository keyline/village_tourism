import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:setu/data/tourist_catalog_repository.dart';
import 'package:setu/models/tourist_listing.dart';

Map<String, dynamic> publicListing({String module = 'tours', int id = 7}) => {
  'id': id,
  'module': module,
  'name': 'Kotpad Craft Trail',
  'short_description': 'Meet artisans',
  'description': 'Village crafts.',
  'state': {'id': 21, 'name': 'Odisha'},
  'district': {'id': 42, 'name': 'Koraput'},
  'villages': [
    {'id': 41, 'name': 'Dasmantpur'},
  ],
  'types': ['Craft'],
  'communities': ['Local artisans', 'Weavers, makers'],
  'details': {'Communities': 'Local artisans'},
  'photos': [
    {
      'id': 9,
      'description': 'Weaving',
      'thumbnail_url':
          '/village_tourism/api/v1/tourist/listings/tours/7/photos/9',
      'url': '/village_tourism/api/v1/tourist/listings/tours/7/photos/9?thumbnail=0',
    },
  ],
  'youtube_video_urls': [],
  'contact_numbers': [],
  'email': null,
  'website': null,
};

void main() {
  test(
    'optional distance supports old responses and rejects invalid values',
    () {
      final base = Uri.parse('https://example.test/api/v1/');
      for (final distance in [null, -1, 'NaN', 'Infinity', 'invalid']) {
        expect(
          TouristListing.fromJson({
            ...publicListing(),
            'distance_km': distance,
          }, base).distanceKm,
          isNull,
        );
      }
      for (final distance in [0, 2.3, '12.5']) {
        expect(
          TouristListing.fromJson({
            ...publicListing(),
            'distance_km': distance,
          }, base).distanceKm,
          double.parse(distance.toString()),
        );
      }
    },
  );
  test('listing recognises SETU enquiry routing while older responses remain compatible', () {
    final base = Uri.parse('http://10.0.2.2/village_tourism/api/v1/');
    final fallback = TouristListing.fromJson({
      ...publicListing(),
      'can_enquire': true,
      'enquiry_handler': 'setu',
      'contact_numbers': ['+91 9876543210'],
    }, base);
    expect(fallback.canEnquire, isTrue);
    expect(fallback.enquiryHandledBySetu, isTrue);
    expect(fallback.contactNumbers, ['+91 9876543210']);
    expect(
      TouristListing.fromJson({
        ...publicListing(),
        'enquiry_handler': 'host',
      }, base).enquiryHandledBySetu,
      isFalse,
    );
    expect(
      TouristListing.fromJson(publicListing(), base).enquiryHandledBySetu,
      isFalse,
    );
  });

  test('public catalogue requests pass filters and pagination and resolve photos on the API host', () async {
    final client = Dio(
      BaseOptions(baseUrl: 'http://10.0.2.2/village_tourism/api/v1/'),
    );
    final repository = TouristCatalogRepository(client: client);
    addTearDown(repository.close);
    final calls = <RequestOptions>[];
    client.interceptors.add(
      InterceptorsWrapper(
        onRequest: (request, handler) {
          calls.add(request);
          expect(request.headers.containsKey('Authorization'), isFalse);
          handler.resolve(
            Response(
              requestOptions: request,
              statusCode: 200,
              data: {
                'data': request.path == 'tourist/listings'
                    ? [publicListing()]
                    : publicListing(),
                if (request.path == 'tourist/listings')
                  'meta': {'current_page': 2, 'last_page': 3, 'total': 45},
              },
            ),
          );
        },
      ),
    );
    final page = await repository.fetchListings(
      filters: {
        'q': 'craft',
        'module': 'tours',
        'village_id': 41,
        'community': 'Local artisans',
      },
      page: 2,
    );
    expect(page.total, 45);
    expect(page.items.single.key, 'tours:7');
    expect(page.items.single.communities, [
      'Local artisans',
      'Weavers, makers',
    ]);
    expect(
      page.items.single.photos.first.url,
      'http://10.0.2.2/village_tourism/api/v1/tourist/listings/tours/7/photos/9?thumbnail=0',
    );
    expect(calls.single.queryParameters, {
      'q': 'craft',
      'module': 'tours',
      'village_id': 41,
      'community': 'Local artisans',
      'page': 2,
    });
    expect((await repository.fetchListing('tours', 7)).details, {
      'Communities': 'Local artisans',
    });
    expect(calls.last.path, 'tourist/listings/tours/7');
  });

  test('malformed pagination, mismatched details and external photo URLs are rejected', () async {
    final client = Dio(BaseOptions(baseUrl: 'https://example.test/api/v1/'));
    final repository = TouristCatalogRepository(client: client);
    addTearDown(repository.close);
    Map<String, dynamic> response = {
      'data': [],
      'meta': {'current_page': 2, 'last_page': 1, 'total': 0},
    };
    client.interceptors.add(
      InterceptorsWrapper(
        onRequest: (request, handler) {
          handler.resolve(
            Response(requestOptions: request, statusCode: 200, data: response),
          );
        },
      ),
    );
    await expectLater(repository.fetchListings(), throwsFormatException);
    response = {'data': publicListing(module: 'events')};
    await expectLater(
      repository.fetchListing('tours', 7),
      throwsFormatException,
    );
    final listing = publicListing();
    (listing['photos'] as List).first['url'] = 'https://untrusted.test/photo';
    response = {'data': listing};
    await expectLater(
      repository.fetchListing('tours', 7),
      throwsFormatException,
    );
    await expectLater(
      repository.fetchListing('users', 7),
      throwsFormatException,
    );
  });
}

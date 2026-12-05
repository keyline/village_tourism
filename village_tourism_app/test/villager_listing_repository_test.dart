import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:setu/data/villager_listing_repository.dart';
import 'package:setu/models/listing.dart';
import 'package:setu/models/villager_listing.dart';

import 'helpers/fake_image_picker.dart';

import 'package:setu/service/api_client.dart';

import 'helpers/fake_api_adapter.dart';

void main() {
  late Dio client;
  late VillagerListingRepository repository;
  final row = {
    'id': 17,
    'title': 'Village art workshop',
    'description': 'Discover village art with our local artists.',
    'type': 'event',
    'category': {'id': 5, 'name': 'Art'},
    'village': {
      'id': 41,
      'name': 'Hadubangi',
      'district': 'Gajapati',
      'state': 'Odisha',
    },
    'host': 'Sita',
    'price': 200,
    'price_unit': 'person',
    'photos': ['assets/images/craft.jpg'],
    'event_date': '2027-01-04T04:30:00Z',
    'event_end_date': '2027-01-04T06:30:00Z',
    'event_venue': 'Village community courtyard',
    'status': 'pending',
    'rejection_reason': null,
    'submission_version': 1,
    'submitted_at': '2026-12-04T10:00:00Z',
    'updated_at': '2026-12-04T10:00:00Z',
  };
  ResponseBody response(Object data, [int status = 200]) =>
      ResponseBody.fromString(
        jsonEncode(data),
        status,
        headers: {
          Headers.contentTypeHeader: ['application/json'],
        },
      );

  setUp(() {
    client = createApiClient(baseUrl: 'https://example.test/api/v1/');
    repository = VillagerListingRepository(client: client);
  });
  tearDown(() => repository.close());

  test('categories and owned listings load every page without leaking bearer tokens to public endpoints', () async {
    final calls = <String>[];
    client.httpClientAdapter = FakeApiAdapter((request) async {
      final page = request.queryParameters['page'] as int;
      calls.add('${request.uri.path}:$page');
      if (request.uri.path.endsWith('/categories')) {
        expect(request.headers['Authorization'], isNull);
        return response({
          'data': [
            {
              'id': page,
              'name': 'Category $page',
              'listing_types': ['event', 'service'],
            },
          ],
          'meta': {'last_page': 2},
        });
      }
      expect(request.headers['Authorization'], 'Bearer token');
      return response({
        'data': [
          {...row, 'id': page},
        ],
        'meta': {'last_page': 2},
      });
    });
    final categories = await repository.fetchCategories();
    expect(categories.map((item) => item.id), [1, 2]);
    expect(categories.first.listingTypes, [
      ListingType.event,
      ListingType.service,
    ]);
    expect(categories.first.supportsType(ListingType.product), isFalse);
    final listings = await repository.fetchListings('token', '9876543210');
    expect(listings.map((item) => item.listing.id), ['1', '2']);
    expect(listings.first.ownerPhone, '9876543210');
    expect(
      listings.first.listing.eventDate!.toUtc(),
      DateTime.utc(2027, 1, 4, 4, 30),
    );
    expect(calls, [
      '/api/v1/categories:1',
      '/api/v1/categories:2',
      '/api/v1/villager/listings:1',
      '/api/v1/villager/listings:2',
    ]);
  });

  test('create, update and retirement send canonical IDs and revisions but no owner or approval fields', () async {
    final calls = <String>[];
    client.httpClientAdapter = FakeApiAdapter((request) async {
      calls.add('${request.method} ${request.uri.path}');
      expect(request.headers['Authorization'], 'Bearer token');
      if (request.method == 'GET') {
        return response({
          'data': [row],
          'meta': {'last_page': 1},
        });
      }
      if (request.uri.path.endsWith('/deactivate')) {
        expect(request.data, {'submission_version': 2});
        return response({
          'data': {...row, 'submission_version': 3, 'status': 'retired'},
        });
      }
      final data = request.data as Map<String, dynamic>;
      expect(data['category_id'], 5);
      expect(data['submission_version'], request.method == 'PUT' ? 1 : 0);
      expect(data['event_date'], '2027-01-04T04:30:00.000Z');
      expect(data.keys, isNot(contains('status')));
      expect(data.keys, isNot(contains('village_id')));
      expect(data.keys, isNot(contains('owner_phone')));
      return response({
        'data': {...row, 'submission_version': request.method == 'PUT' ? 2 : 1},
      }, request.method == 'PUT' ? 200 : 201);
    });
    final original = (await repository.fetchListings(
      'token',
      '9876543210',
    )).single;
    final created = await repository.save(
      'token',
      '9876543210',
      original.listing,
      version: 0,
    );
    expect(created.submissionVersion, 1);
    final updated = await repository.save(
      'token',
      '9876543210',
      original.listing,
      id: '17',
      version: 1,
    );
    expect(updated.submissionVersion, 2);
    expect(
      (await repository.deactivate(
        'token',
        '9876543210',
        updated,
      )).submissionVersion,
      3,
    );
    expect(calls, [
      'GET /api/v1/villager/listings',
      'POST /api/v1/villager/listings',
      'PUT /api/v1/villager/listings/17',
      'POST /api/v1/villager/listings/17/deactivate',
    ]);
  });

  test('reactivation posts updated details and the current revision to its dedicated endpoint', () async {
    final calls = <String>[];
    client.httpClientAdapter = FakeApiAdapter((request) async {
      calls.add('${request.method} ${request.uri.path}');
      if (request.method == 'GET') {
        return response({
          'data': [
            {...row, 'status': 'retired', 'submission_version': 2},
          ],
          'meta': {'last_page': 1},
        });
      }
      expect(request.headers['Authorization'], 'Bearer token');
      expect(request.data['submission_version'], 2);
      expect(request.data['title'], row['title']);
      expect(request.data['category_id'], 5);
      return response({
        'data': {...row, 'status': 'pending', 'submission_version': 3},
      });
    });
    final inactive = (await repository.fetchListings(
      'token',
      '9876543210',
    )).single;
    expect(inactive.status.label, 'Inactive');
    final saved = await repository.save(
      'token',
      '9876543210',
      inactive.listing,
      id: '17',
      version: inactive.submissionVersion,
      reactivate: true,
    );
    expect(saved.status.label, 'Pending review');
    expect(saved.submissionVersion, 3);
    expect(calls, [
      'GET /api/v1/villager/listings',
      'POST /api/v1/villager/listings/17/reactivate',
    ]);
  });

  test('malformed pagination and authentication failures propagate without a dummy fallback', () async {
    client.httpClientAdapter = FakeApiAdapter(
      (_) async => response({
        'data': [row],
        'meta': {'last_page': 0},
      }),
    );
    await expectLater(
      repository.fetchListings('token', '9876543210'),
      throwsFormatException,
    );
    client.httpClientAdapter = FakeApiAdapter(
      (_) async => response({'message': 'Please sign in again.'}, 401),
    );
    await expectLater(
      repository.fetchListings('token', '9876543210'),
      throwsA(
        isA<DioException>().having(
          (error) => error.response?.statusCode,
          'status',
          401,
        ),
      ),
    );
  });
  for (final mode in ['create', 'edit', 'reactivate']) {
    test(
      '$mode uploads indexed files and retained references with authorization',
      () async {
        final bytes = await FakeImagePicker.image().readAsBytes();
        final selected = Uri.dataFromBytes(
          bytes,
          mimeType: 'image/png',
        ).toString();
        const savedPhoto =
            'listing-photos/01234567-1234-1234-1234-123456789abc.png';
        final details = VillagerListing.fromJson({
          ...row,
          'photos': [selected, savedPhoto, 'assets/images/craft.jpg'],
        }, ownerPhone: '9876543210').listing;
        client.httpClientAdapter = FakeApiAdapter((request) async {
          expect(request.method, 'POST');
          expect(request.headers['Authorization'], 'Bearer token');
          expect(request.contentType, startsWith('multipart/form-data'));
          expect(request.sendTimeout, const Duration(minutes: 2));
          expect(
            request.uri.path,
            mode == 'create'
                ? '/api/v1/villager/listings'
                : mode == 'edit'
                ? '/api/v1/villager/listings/17'
                : '/api/v1/villager/listings/17/reactivate',
          );
          final data = request.data as FormData;
          final fields = Map.fromEntries(data.fields);
          expect(fields['_method'], mode == 'edit' ? 'PUT' : isNull);
          expect(fields['photos[1]'], savedPhoto);
          expect(fields['photos[2]'], 'assets/images/craft.jpg');
          expect(fields['submission_version'], mode == 'create' ? '0' : '1');
          expect(fields['event_date'], '2027-01-04T04:30:00.000Z');
          expect(data.files.single.key, 'photos[0]');
          expect(data.files.single.value.length, bytes.length);
          expect(data.files.single.value.contentType.toString(), 'image/png');
          expect(
            fields.values.any((value) => value.startsWith('data:')),
            isFalse,
          );
          return response({
            'data': {
              ...row,
              'photos': [savedPhoto],
            },
          }, mode == 'create' ? 201 : 200);
        });
        final saved = await repository.save(
          'token',
          '9876543210',
          details,
          id: mode == 'create' ? null : '17',
          version: mode == 'create' ? 0 : 1,
          reactivate: mode == 'reactivate',
        );
        expect(saved.listing.photos, [savedPhoto]);
      },
    );
  }

  test('photo bytes use the configured API host and bearer token; external references are rejected', () async {
    const reference = 'listing-photos/01234567-1234-1234-1234-123456789abc.png';
    client.httpClientAdapter = FakeApiAdapter((request) async {
      expect(
        request.uri.toString(),
        'https://example.test/api/v1/villager/photos/01234567-1234-1234-1234-123456789abc.png',
      );
      expect(request.headers['Authorization'], 'Bearer token');
      return ResponseBody.fromBytes(
        [1, 2, 3],
        200,
        headers: {
          Headers.contentTypeHeader: ['image/png'],
        },
      );
    });
    expect(await repository.fetchPhoto('token', reference), [1, 2, 3]);
    await expectLater(
      repository.fetchPhoto('token', 'https://other.test/photo.png'),
      throwsFormatException,
    );
    await expectLater(
      repository.fetchPhoto('token', 'listing-photos/../../private.jpg'),
      throwsFormatException,
    );
  });
}

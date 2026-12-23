import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:setu/data/villager_content_repository.dart';
import 'package:setu/service/api_client.dart';
import 'package:setu/service/app_constants.dart';
import 'package:setu/models/listing_photo.dart';
import 'package:setu/models/listing_coordinates.dart';

import 'helpers/fake_image_picker.dart';

Map<String, dynamic> contentJson({int id = 7, int version = 1}) => {
  'id': id,
  'module': 'tours',
  'name': 'Craft walk',
  'status': 'pending',
  'version': version,
  'updated_at': '2026-12-07T10:00:00Z',
  'values': {
    'name': 'Craft walk',
    'state_id': 21,
    'district_id': 42,
    'village_ids': [41],
  },
  'photos': [],
};
ResponseBody jsonResponse(Object data) => ResponseBody.fromString(
  jsonEncode(data),
  200,
  headers: {
    Headers.contentTypeHeader: ['application/json'],
  },
);

void main() {
  late Dio client;
  late VillagerContentRepository repository;
  setUp(() {
    client = createApiClient(baseUrl: 'https://example.test/api/v1/');
    repository = VillagerContentRepository(client: client);
  });
  tearDown(() => repository.close());

  test('area lookup retains regional overview zoom and explanation', () async {
    client.httpClientAdapter = CaptureContentAdapter((request, body) async {
      expect(request.headers['Authorization'], 'Bearer test-token');
      return jsonResponse({
        'latitude': 20.5,
        'longitude': 84.5,
        'zoom': 7,
        'source': 'state_overview',
        'message': 'Showing an overview of Odisha.',
      });
    });
    final area = await repository.fetchMapCenter('test-token', {
      'state_id': 1,
      'district_id': 2,
    });
    expect(area.point.latitude, 20.5);
    expect(area.point.longitude, 84.5);
    expect(area.zoom, 7);
    expect(area.message, 'Showing an overview of Odisha.');
  });

  test(
    'portrait map requests retain authorization and the viewport dimensions',
    () async {
      client.httpClientAdapter = CaptureContentAdapter((request, body) async {
        expect(request.headers['Authorization'], 'Bearer test-token');
        expect(request.queryParameters, {
          'latitude': 19.1,
          'longitude': 82.1,
          'zoom': 16,
          'width': 360,
          'height': 480,
        });
        return ResponseBody.fromBytes([1, 2, 3], 200);
      });
      expect(
        await repository.fetchLocationMap(
          'test-token',
          const ListingCoordinates(19.1, 82.1),
          16,
          height: 480,
        ),
        [1, 2, 3],
      );
    },
  );

  test(
    'owner detail parses map and visitor content without public photo URLs',
    () async {
      client.httpClientAdapter = CaptureContentAdapter((request, body) async {
        expect(request.headers['Authorization'], 'Bearer test-token');
        return jsonResponse({
          'data': {
            ...contentJson(),
            'photos': [
              {'id': 8, 'description': 'Private image'},
            ],
            'preview': {
              'id': 7,
              'module': 'tours',
              'name': 'Craft walk',
              'description': 'Discover our community.',
              'description_html': '<p>Discover our community.</p>',
              'state': {'id': 21, 'name': 'Odisha'},
              'district': {'id': 42, 'name': 'Koraput'},
              'villages': [
                {
                  'id': 41,
                  'name': 'Dasmantpur',
                  'latitude': 19.04568,
                  'longitude': 82.921246,
                  'airports': ['Local Airport'],
                  'rail_stations': ['Local Station'],
                },
              ],
              'types': ['Cultural'],
              'communities': ['Weavers, makers'],
              'details': {'Communities': 'Weavers, makers'},
              'photos': [],
              'youtube_video_urls': [],
              'contact_numbers': [],
              'can_enquire': false,
            },
          },
        });
      });
      final record = await repository.fetchRecord('test-token', 'tours', 7);
      expect(record.photos.single.id, 8);
      expect(record.preview!.photos, isEmpty);
      expect(record.preview!.communities, ['Weavers, makers']);
      expect(record.preview!.locationsForMap.single.latitude, 19.04568);
      expect(record.preview!.travelConnections.single.airports, [
        'Local Airport',
      ]);
      expect(record.preview!.canEnquire, isFalse);
    },
  );

  test('authenticated metadata and paginated records use centralized module endpoints', () async {
    final pages = <int>[];
    client.httpClientAdapter = CaptureContentAdapter((request, body) async {
      expect(request.headers['Authorization'], 'Bearer test-token');
      if (request.uri.path.endsWith('/modules')) {
        return jsonResponse({
          'data': [
            {'id': 'tours', 'label': 'Tours', 'counts': <String, int>{}},
          ],
        });
      }
      if (request.uri.path.endsWith('/options')) {
        return jsonResponse({
          'data': {
            'module': 'tours',
            'label': 'Tours',
            'singular_label': 'Tour',
            'village_required': true,
            'defaults': {'category_id': 3},
            'fields': [
              {
                'name': 'name',
                'label': 'Tour name',
                'kind': 'text',
                'required': true,
                'max_length': 150,
                'options': [],
                'when': [],
              },
            ],
          },
        });
      }
      if (request.uri.path.endsWith('/tours')) {
        final page = request.queryParameters['page'] as int;
        pages.add(page);
        return jsonResponse({
          'data': [contentJson(id: page)],
          'meta': {'last_page': 2},
        });
      }
      return jsonResponse({'data': contentJson()});
    });
    final modules = await repository.fetchModules('test-token');
    expect(modules.single.counts, isEmpty);
    final options = await repository.fetchOptions('test-token', 'tours');
    expect(options.fields.single.maxLength, 150);
    expect(options.singularLabel, 'Tour');
    expect(options.fields.single.visible({}), isTrue);
    final records = await repository.fetchRecords('test-token', 'tours');
    expect(pages, [1, 2]);
    expect(records.map((item) => item.id), [1, 2]);
    expect((await repository.fetchRecord('test-token', 'tours', 7)).version, 1);
  });

  test('real multipart uploads include photo bytes, descriptions and immutable edit versions', () async {
    final image = await FakeImagePicker.image().readAsBytes();
    final dataUri = Uri.dataFromBytes(image, mimeType: 'image/png').toString();
    var requests = 0;
    client.httpClientAdapter = CaptureContentAdapter((request, bytes) async {
      requests++;
      expect(request.method, 'POST');
      expect(request.headers['Authorization'], 'Bearer test-token');
      expect(request.sendTimeout, AppConstants.uploadTimeout);
      final form = request.data as FormData;
      final details = jsonDecode(
        form.fields.firstWhere((field) => field.key == 'details').value,
      ) as Map;
      expect(details['name'], 'Craft walk');
      expect(details.containsKey('created_by'), isFalse);
      if (requests == 1) {
        expect(request.uri.path, '/api/v1/villager/content/tours');
        expect(details.containsKey('version'), isFalse);
        expect(form.files.single.key, 'photos[0][file]');
        expect(form.files.single.value.contentType.toString(), 'image/png');
        expect(
          form.fields
              .firstWhere((field) => field.key == 'photos[0][description]')
              .value,
          'Handloom craft',
        );
        expect(
          String.fromCharCodes(bytes),
          contains(String.fromCharCodes(image)),
        );
      } else {
        expect(request.uri.path, '/api/v1/villager/content/tours/7/reactivate');
        expect(details['version'], 4);
        expect(details['remove_photo_ids'], [10]);
        expect(details['existing_photo_descriptions'], {
          '11': 'Updated description',
        });
      }
      return jsonResponse({
        'data': contentJson(version: requests == 1 ? 1 : 5),
      });
    });
    final first = await repository.save(
      'test-token',
      'tours',
      {'name': 'Craft walk'},
      photos: [dataUri],
      photoDescriptions: ['Handloom craft'],
    );
    expect(first.id, 7);
    final edited = await repository.save(
      'test-token',
      'tours',
      {'name': 'Craft walk'},
      id: 7,
      version: 4,
      reactivate: true,
      removedPhotoIds: [10],
      existingPhotoDescriptions: {11: 'Updated description'},
    );
    expect(edited.version, 5);
  });

  test('private photos carry authentication and malformed local photos are rejected before sending', () async {
    final png = await FakeImagePicker.image().readAsBytes();
    var requests = 0;
    client.httpClientAdapter = CaptureContentAdapter((request, body) async {
      requests++;
      expect(request.uri.path, '/api/v1/villager/content/tours/7/photos/8');
      expect(request.queryParameters['thumbnail'], requests == 1 ? 1 : 0);
      expect(request.headers['Authorization'], 'Bearer test-token');
      return ResponseBody.fromBytes(
        png,
        200,
        headers: {
          Headers.contentTypeHeader: ['image/png'],
        },
      );
    });
    expect(await repository.photo('test-token', 'tours', 7, 8), png);
    expect(
      await repository.photo('test-token', 'tours', 7, 8, thumbnail: false),
      png,
    );
    await expectLater(
      repository.save(
        'test-token',
        'tours',
        {'name': 'Craft walk'},
        photos: ['assets/images/craft.jpg'],
      ),
      throwsFormatException,
    );
    final oversized = Uint8List(ListingPhoto.maximumBytes + 1)
      ..setRange(0, png.length, png);
    await expectLater(
      repository.save(
        'test-token',
        'tours',
        {'name': 'Craft walk'},
        photos: [
          Uri.dataFromBytes(oversized, mimeType: 'image/png').toString(),
        ],
      ),
      throwsFormatException,
    );
    expect(requests, 2);
  });

  test(
    'all six listing modules send the prepared photo and its description',
    () async {
      final image = await FakeImagePicker.image().readAsBytes();
      final photo = Uri.dataFromBytes(image, mimeType: 'image/png').toString();
      final modules = <String>[];
      client.httpClientAdapter = CaptureContentAdapter((request, body) async {
        modules.add(request.uri.pathSegments.last);
        final form = request.data as FormData;
        expect(
          form.files.single.value.length,
          lessThanOrEqualTo(ListingPhoto.maximumBytes),
        );
        expect(form.files.single.value.length, image.length);
        expect(
          form.fields
              .singleWhere((field) => field.key == 'photos[0][description]')
              .value,
          'Village photo',
        );
        return jsonResponse({'data': contentJson()});
      });
      for (final module in [
        'tours',
        'attractions',
        'events',
        'accommodations',
        'offerings',
        'local-businesses',
      ]) {
        await repository.save(
          'test-token',
          module,
          {'name': 'Village listing'},
          photos: [photo],
          photoDescriptions: ['Village photo'],
        );
      }
      expect(modules, [
        'tours',
        'attractions',
        'events',
        'accommodations',
        'offerings',
        'local-businesses',
      ]);
    },
  );
}

class CaptureContentAdapter implements HttpClientAdapter {
  CaptureContentAdapter(this.respond);
  final Future<ResponseBody> Function(RequestOptions, List<int>) respond;
  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    final bytes = BytesBuilder();
    if (requestStream != null) {
      await for (final chunk in requestStream) {
        bytes.add(chunk);
      }
    }
    return respond(options, bytes.takeBytes());
  }

  @override
  void close({bool force = false}) {}
}

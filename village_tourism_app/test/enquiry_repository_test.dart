import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:setu/data/enquiry_repository.dart';
import 'package:setu/models/enquiry.dart';

import 'helpers/fake_api_adapter.dart';

Map<String, dynamic> enquiryJson() => {
  'id': 4,
  'reference': 'ENQ-000004',
  'status': 'pending',
  'name': 'Mira',
  'email': 'mira@example.test',
  'phone': '',
  'message': 'Please share details about the trail.',
  'created_at': '2026-12-10T06:30:00+00:00',
  'listing': {
    'id': 7,
    'module': 'tours',
    'name': 'Village craft trail',
    'location': 'Koraput, Odisha',
  },
};

void main() {
  test(
    'current titles are displayed while the original enquiry name is retained',
    () {
      final json = enquiryJson();
      json['listing'] = {
        ...json['listing'] as Map<String, dynamic>,
        'current_name': 'Renamed village experience',
        'display_name': 'Renamed village experience',
        'available': true,
      };
      final enquiry = Enquiry.fromJson(json);
      expect(enquiry.listingName, 'Village craft trail');
      expect(enquiry.displayListingName, 'Renamed village experience');
      expect(enquiry.listingRenamed, isTrue);
      expect(enquiry.listingAvailable, isTrue);
    },
  );

  test('unavailable listings preserve their saved enquiry title', () {
    final json = enquiryJson();
    json['listing'] = {
      ...json['listing'] as Map<String, dynamic>,
      'current_name': null,
      'display_name': 'Village craft trail',
      'available': false,
    };
    final enquiry = Enquiry.fromJson(json);
    expect(enquiry.displayListingName, 'Village craft trail');
    expect(enquiry.listingRenamed, isFalse);
    expect(enquiry.listingAvailable, isFalse);
  });

  test(
    'older API responses retain their title without an unavailable warning',
    () {
      final enquiry = Enquiry.fromJson(enquiryJson());
      expect(enquiry.displayListingName, 'Village craft trail');
      expect(enquiry.listingRenamed, isFalse);
      expect(enquiry.listingAvailable, isNull);
    },
  );

  test('requests use role-specific endpoints, bearer authentication and only allowed form fields', () async {
    final requests = <RequestOptions>[];
    final dio = Dio(BaseOptions(baseUrl: 'http://localhost/api/v1/'));
    dio.httpClientAdapter = FakeApiAdapter((request) async {
      requests.add(request);
      final body = request.path.endsWith('/reply')
          ? {
              'data': {
                ...enquiryJson(),
                'status': 'replied',
                'reply': {
                  'message': 'A saved reply.',
                  'name': 'Village host',
                  'replied_at': '2026-12-10T07:30:00+00:00',
                },
              },
            }
          : request.method == 'GET' && request.path.endsWith('/enquiries')
          ? {
              'data': [enquiryJson()],
              'meta': {'current_page': 1, 'last_page': 1, 'total': 1},
            }
          : {'data': enquiryJson()};
      return ResponseBody.fromString(
        jsonEncode(body),
        200,
        headers: {
          'content-type': ['application/json'],
        },
      );
    });
    final repository = EnquiryRepository(client: dio);
    addTearDown(repository.close);
    final created = await repository.submit(
      'tourist-token',
      module: 'tours',
      contentId: 7,
      name: ' Mira ',
      phone: '',
      message: ' Please share details about the trail. ',
      requestKey: 'a' * 32,
    );
    expect(created.id, 4);
    expect(requests.first.path, 'tourist/listings/tours/7/enquiries');
    expect(requests.first.headers['Authorization'], 'Bearer tourist-token');
    expect(requests.first.data, {
      'name': 'Mira',
      'phone': '',
      'message': 'Please share details about the trail.',
      'request_key': 'a' * 32,
    });
    final tourist = await repository.fetchInbox('tourist-token');
    expect(tourist.total, 1);
    final host = await repository.fetchInbox('host-token', host: true);
    expect(host.items.single.id, 4);
    expect(requests.last.path, 'villager/enquiries');
    expect(requests.last.headers['Authorization'], 'Bearer host-token');
    await repository.fetchEnquiry('host-token', 4, host: true);
    expect(requests.last.path, 'villager/enquiries/4');
    final answered = await repository.reply(
      'host-token',
      4,
      ' A saved reply. ',
    );
    expect(requests.last.path, 'villager/enquiries/4/reply');
    expect(requests.last.headers['Authorization'], 'Bearer host-token');
    expect(requests.last.data, {'message': 'A saved reply.'});
    expect(answered.status, 'replied');
    expect(answered.reply!.message, 'A saved reply.');
    expect(answered.reply!.name, 'Village host');
    expect(
      answered.reply!.repliedAt.toUtc(),
      DateTime.utc(2026, 12, 10, 7, 30),
    );
  });

  test(
    'mismatched listing, detail ID and pagination responses are rejected',
    () async {
      var response = <String, dynamic>{'data': enquiryJson()};
      final dio = Dio(BaseOptions(baseUrl: 'http://localhost/api/v1/'));
      dio.httpClientAdapter = FakeApiAdapter(
        (_) async => ResponseBody.fromString(
          jsonEncode(response),
          200,
          headers: {
            'content-type': ['application/json'],
          },
        ),
      );
      final repository = EnquiryRepository(client: dio);
      addTearDown(repository.close);
      await expectLater(
        repository.submit(
          'token',
          module: 'local-businesses',
          contentId: 7,
          name: 'Mira',
          phone: '',
          message: 'A message for the host.',
          requestKey: 'a' * 32,
        ),
        throwsFormatException,
      );
      await expectLater(
        repository.fetchEnquiry('token', 5),
        throwsFormatException,
      );
      await expectLater(
        repository.reply('token', 4, 'A reply.'),
        throwsFormatException,
      );
      response = {
        'data': {
          ...enquiryJson(),
          'status': 'replied',
          'reply': {
            'message': 'A saved reply.',
            'name': 'Village host',
            'replied_at': '2026-12-10T07:30:00+00:00',
          },
        },
      };
      await expectLater(
        repository.reply('token', 5, 'A reply.'),
        throwsFormatException,
      );
      response = {
        'data': [enquiryJson()],
        'meta': {'current_page': 2, 'last_page': 2, 'total': 1},
      };
      await expectLater(repository.fetchInbox('token'), throwsFormatException);
    },
  );
}

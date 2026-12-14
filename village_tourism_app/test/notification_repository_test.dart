import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:setu/data/notification_repository.dart';
import 'package:setu/models/app_notification.dart';
import 'package:setu/navigator/app_routes.dart';

import 'helpers/fake_api_adapter.dart';

Map<String, dynamic> notificationJson({
  String kind = 'enquiry-replied',
  Map<String, dynamic>? target,
}) => {
  'id': '00000000-0000-4000-8000-000000000001',
  'kind': kind,
  'title': 'Reply received',
  'message': 'Village craft trail',
  'target': target ?? {'id': 7},
  'created_at': '2026-12-10T12:00:00+00:00',
  'read_at': null,
};

void main() {
  test('only known role-appropriate destinations can be opened', () {
    for (final entry in [
      ('enquiry-replied', false, AppRoutes.enquiryDetails),
      ('enquiry-received', true, AppRoutes.villagerEnquiryDetails),
      ('listing-reviewed', true, AppRoutes.villagerViewContent),
      ('application-reviewed', true, AppRoutes.villagerApproval),
    ]) {
      final json = notificationJson(
        kind: entry.$1,
        target: {'id': 7, 'module': 'tours'},
      );
      expect(AppNotification.fromJson(json, host: entry.$2).route, entry.$3);
      expect(
        () => AppNotification.fromJson(json, host: !entry.$2),
        throwsFormatException,
      );
    }
    for (final row in [
      notificationJson(kind: 'https://evil.test'),
      notificationJson(target: {'id': -1}),
      notificationJson(target: {'id': '7'}),
      notificationJson()..['id'] = 'bad-id',
      notificationJson()..['created_at'] = 'bad-date',
      notificationJson()..['read_at'] = 'bad-date',
      notificationJson(
        kind: 'listing-reviewed',
        target: {'id': 7, 'module': '../admin'},
      ),
    ]) {
      expect(
        () => AppNotification.fromJson(
          row,
          host: row['kind'] == 'listing-reviewed',
        ),
        throwsFormatException,
      );
    }
  });

  test('requests authenticate each role and validate read responses', () async {
    final requests = <RequestOptions>[];
    Map<String, dynamic>? override;
    final dio = Dio(BaseOptions(baseUrl: 'http://localhost/api/v1/'));
    dio.httpClientAdapter = FakeApiAdapter((request) async {
      requests.add(request);
      final host = request.path.startsWith('villager/');
      final row = notificationJson(
        kind: host ? 'enquiry-received' : 'enquiry-replied',
      );
      final body =
          override ??
          (request.method == 'GET'
              ? {
                  'data': [row],
                  'unread_count': 25,
                  'meta': {'current_page': 2, 'last_page': 2, 'total': 25},
                }
              : request.path.endsWith('/read-all')
              ? {'unread_count': 0}
              : {
                  'data': {...row, 'read_at': '2026-12-10T12:01:00Z'},
                  'unread_count': 24,
                });
      return ResponseBody.fromString(
        jsonEncode(body),
        200,
        headers: {
          'content-type': ['application/json'],
        },
      );
    });
    final repository = NotificationRepository(client: dio);
    addTearDown(repository.close);
    final page = await repository.fetchInbox(
      'tourist-token',
      host: false,
      page: 2,
      unread: true,
    );
    expect(page.unreadCount, 25);
    expect(requests.last.path, 'tourist/notifications');
    expect(requests.last.queryParameters, {'page': 2, 'unread': 1});
    expect(requests.last.headers['Authorization'], 'Bearer tourist-token');
    await repository.fetchInbox('host-token', host: true, page: 2);
    expect(requests.last.path, 'villager/notifications');
    expect(requests.last.headers['Authorization'], 'Bearer host-token');
    final read = await repository.markRead(
      'tourist-token',
      page.items.single.id,
      host: false,
    );
    expect(read.item.isRead, isTrue);
    expect(requests.last.data, isNull);
    expect(await repository.markAllRead('host-token', host: true), 0);
    expect(requests.last.path, 'villager/notifications/read-all');
    override = {'unread_count': -1};
    await expectLater(
      repository.markAllRead('host-token', host: true),
      throwsFormatException,
    );
    override = {
      'data': [notificationJson()],
      'unread_count': 1,
      'meta': {'current_page': 1, 'last_page': 1, 'total': 1},
    };
    await expectLater(
      repository.fetchInbox('token', host: false, page: 2),
      throwsFormatException,
    );
    override = {'data': notificationJson(), 'unread_count': 1};
    await expectLater(
      repository.markRead('token', page.items.single.id, host: false),
      throwsFormatException,
    );
  });
}

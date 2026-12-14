import 'dart:math';

import 'package:setu/data/notification_repository.dart';
import 'package:setu/models/app_notification.dart';
import 'package:setu/navigator/app_routes.dart';

AppNotification notificationFixture({
  int id = 1,
  bool host = false,
  DateTime? readAt,
}) => AppNotification(
  id: '00000000-0000-4000-8000-${id.toString().padLeft(12, '0')}',
  title: host ? 'New enquiry' : 'Reply received',
  message: 'Village craft trail',
  date: DateTime.utc(2026, 12, 10, 12),
  readAt: readAt,
  route: host ? AppRoutes.villagerEnquiryDetails : AppRoutes.enquiryDetails,
  parameters: {'enquiryId': '$id'},
);

class FakeNotificationRepository extends NotificationRepository {
  FakeNotificationRepository({String Function(String)? identity})
    : identity = identity ?? ((token) => token);
  final String Function(String) identity;
  final Map<String, List<AppNotification>> records = {};
  final List<({String token, bool host, int page, bool unread})> requests = [];
  Future<NotificationPage> Function(String, bool, int, bool)? loader;
  Future<NotificationRead> Function(String, String, bool)? reader;
  Future<int> Function(String, bool)? allReader;

  String key(String token, bool host) =>
      '${host ? 'villager' : 'tourist'}:${identity(token)}';

  @override
  Future<NotificationPage> fetchInbox(
    String token, {
    required bool host,
    int page = 1,
    bool unread = false,
  }) async {
    requests.add((token: token, host: host, page: page, unread: unread));
    if (loader != null) return loader!(token, host, page, unread);
    final all = records[key(token, host)] ?? [];
    final visible = all.where((entry) => !unread || !entry.isRead).toList();
    return (
      items: visible.skip((page - 1) * 20).take(20).toList(),
      page: page,
      lastPage: max(1, (visible.length / 20).ceil()),
      total: visible.length,
      unreadCount: all.where((entry) => !entry.isRead).length,
    );
  }

  @override
  Future<NotificationRead> markRead(
    String token,
    String id, {
    required bool host,
  }) async {
    if (reader != null) return reader!(token, id, host);
    final items = records[key(token, host)]!;
    final index = items.indexWhere((entry) => entry.id == id);
    items[index] = items[index].asRead(DateTime.now());
    return (
      item: items[index],
      unreadCount: items.where((entry) => !entry.isRead).length,
    );
  }

  @override
  Future<int> markAllRead(String token, {required bool host}) async {
    if (allReader != null) return allReader!(token, host);
    records[key(token, host)] = (records[key(token, host)] ?? [])
        .map((entry) => entry.asRead(DateTime.now()))
        .toList();
    return 0;
  }
}

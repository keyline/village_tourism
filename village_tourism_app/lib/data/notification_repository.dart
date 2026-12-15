import 'package:dio/dio.dart';

import '../providers/connection_provider.dart';

import '../models/app_notification.dart';
import '../service/api_client.dart';

typedef NotificationPage = ({
  List<AppNotification> items,
  int page,
  int lastPage,
  int total,
  int unreadCount,
});
typedef NotificationRead = ({AppNotification item, int unreadCount});

class NotificationRepository {
  NotificationRepository({this._client, this._connection});
  final ConnectionProvider? _connection;
  Dio? _client;
  Dio get _dio => _client ??= createApiClient(connection: _connection);
  Options _authorized(String token) =>
      Options(headers: {'Authorization': 'Bearer $token'});
  String _path(bool host) => '${host ? 'villager' : 'tourist'}/notifications';

  Future<NotificationPage> fetchInbox(
    String token, {
    required bool host,
    int page = 1,
    bool unread = false,
  }) async {
    final response = await _dio.get<Map<String, dynamic>>(
      _path(host),
      options: _authorized(token),
      queryParameters: {'page': page, 'unread': unread ? 1 : 0},
    );
    if (response.data
        case {
          'data': final List rows,
          'unread_count': final int count,
          'meta': {
            'current_page': final int current,
            'last_page': final int last,
            'total': final int total,
          },
        }
        when current == page && last >= 1 && total >= 0 && count >= 0) {
      return (
        items: List<AppNotification>.unmodifiable(
          rows.map(
            (row) => AppNotification.fromJson(
              row as Map<String, dynamic>,
              host: host,
            ),
          ),
        ),
        page: current,
        lastPage: last,
        total: total,
        unreadCount: count,
      );
    }
    throw const FormatException('Invalid notification pages.');
  }

  Future<NotificationRead> markRead(
    String token,
    String id, {
    required bool host,
  }) async {
    final response = await _dio.post<Map<String, dynamic>>(
      '${_path(host)}/$id/read',
      options: _authorized(token),
    );
    if (response.data
        case {
          'data': final Map<String, dynamic> data,
          'unread_count': final int count,
        }
        when count >= 0) {
      final item = AppNotification.fromJson(data, host: host);
      if (item.id == id && item.isRead) return (item: item, unreadCount: count);
    }
    throw const FormatException('Invalid notification read status.');
  }

  Future<int> markAllRead(String token, {required bool host}) async {
    final response = await _dio.post<Map<String, dynamic>>(
      '${_path(host)}/read-all',
      options: _authorized(token),
    );
    if (response.data case {'unread_count': final int count} when count >= 0) {
      return count;
    }
    throw const FormatException('Invalid unread count.');
  }

  void close() => _client?.close(force: true);
}

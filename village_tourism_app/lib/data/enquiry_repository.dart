import 'package:dio/dio.dart';

import '../providers/connection_provider.dart';

import '../models/enquiry.dart';
import '../service/api_client.dart';

typedef EnquiryPage = ({
  List<Enquiry> items,
  int page,
  int lastPage,
  int total,
});

class EnquiryRepository {
  EnquiryRepository({this._client, this._connection});
  final ConnectionProvider? _connection;
  Dio? _client;
  Dio get _dio => _client ??= createApiClient(connection: _connection);
  Options _authorized(String token) =>
      Options(headers: {'Authorization': 'Bearer $token'});

  Future<EnquiryPage> fetchInbox(
    String token, {
    bool host = false,
    int page = 1,
  }) async {
    final response = await _dio.get<Map<String, dynamic>>(
      '${host ? 'villager' : 'tourist'}/enquiries',
      options: _authorized(token),
      queryParameters: {'page': page},
    );
    final body = response.data;
    if (body
        case {
          'data': final List rows,
          'meta': {
            'current_page': final int current,
            'last_page': final int last,
            'total': final int total,
          },
        }
        when current == page && last >= current && total >= 0) {
      return (
        items: List<Enquiry>.unmodifiable(
          rows.map((row) => Enquiry.fromJson(row as Map<String, dynamic>)),
        ),
        page: current,
        lastPage: last,
        total: total,
      );
    }
    throw const FormatException('Invalid enquiry pages.');
  }

  Future<Enquiry> fetchEnquiry(
    String token,
    int id, {
    bool host = false,
  }) async {
    final response = await _dio.get<Map<String, dynamic>>(
      '${host ? 'villager' : 'tourist'}/enquiries/$id',
      options: _authorized(token),
    );
    final enquiry = Enquiry.fromJson(
      response.data!['data'] as Map<String, dynamic>,
    );
    if (enquiry.id != id) throw const FormatException('Invalid enquiry.');
    return enquiry;
  }

  Future<Enquiry> submit(
    String token, {
    required String module,
    required int contentId,
    required String name,
    required String phone,
    required String message,
    required String requestKey,
  }) async {
    final response = await _dio.post<Map<String, dynamic>>(
      'tourist/listings/$module/$contentId/enquiries',
      options: _authorized(token),
      data: {
        'name': name.trim(),
        'phone': phone.trim(),
        'message': message.trim(),
        'request_key': requestKey,
      },
    );
    final enquiry = Enquiry.fromJson(
      response.data!['data'] as Map<String, dynamic>,
    );
    if (enquiry.module != module || enquiry.contentId != contentId) {
      throw const FormatException('Invalid enquiry listing.');
    }
    return enquiry;
  }

  Future<Enquiry> reply(String token, int id, String message) async {
    final response = await _dio.post<Map<String, dynamic>>(
      'villager/enquiries/$id/reply',
      options: _authorized(token),
      data: {'message': message.trim()},
    );
    final enquiry = Enquiry.fromJson(
      response.data!['data'] as Map<String, dynamic>,
    );
    if (enquiry.id != id ||
        enquiry.status != 'replied' ||
        enquiry.reply == null) {
      throw const FormatException('Invalid enquiry reply.');
    }
    return enquiry;
  }

  void close() => _client?.close(force: true);
}

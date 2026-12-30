import 'package:dio/dio.dart';

import '../service/api_client.dart';

class PushDeviceRepository {
  PushDeviceRepository({this._client});

  Dio? _client;
  Dio get _dio => _client ??= createApiClient();
  String _path(bool host) => '${host ? 'villager' : 'tourist'}/push-device';
  Options _authorized(String token) =>
      Options(headers: {'Authorization': 'Bearer $token'});

  Future<String?> register(
    String token, {
    required bool host,
    required String installationKey,
    required String fid,
    required String platform,
  }) async {
    final response = await _dio.put<Map<String, dynamic>>(
      _path(host),
      options: _authorized(token),
      data: {
        'installation_key': installationKey,
        'fid': fid,
        'platform': platform,
      },
    );
    if (response.data case {'data': {'registered': false}}) return null;
    if (response.data
        case {'data': {'registered': true, 'binding_id': final String id}}
        when RegExp(
          r'^[a-fA-F0-9]{8}-[a-fA-F0-9]{4}-[a-fA-F0-9]{4}-[a-fA-F0-9]{4}-[a-fA-F0-9]{12}$',
        ).hasMatch(id)) {
      return id;
    }
    throw const FormatException('Invalid push registration.');
  }

  Future<void> remove(
    String token, {
    required bool host,
    required String installationKey,
  }) async {
    await _dio.delete<void>(
      _path(host),
      options: _authorized(token),
      data: {'installation_key': installationKey},
    );
  }

  void close() => _client?.close(force: true);
}

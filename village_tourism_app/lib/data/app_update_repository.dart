import 'package:dio/dio.dart';

import '../models/app_update_policy.dart';
import '../service/api_client.dart';
import '../service/api_endpoints.dart';

class AppUpdateRepository {
  AppUpdateRepository({this._client});

  Dio? _client;
  Dio get _dio => _client ??= createApiClient();

  Future<AppUpdatePolicy> fetchPolicy(MobilePlatform platform) async {
    // A failed background update check must not hide an otherwise working app.
    final response = await _dio.get<Map<String, dynamic>>(
      ApiEndpoints.appUpdates,
      options: Options(
        receiveTimeout: const Duration(seconds: 8),
        sendTimeout: const Duration(seconds: 8),
        followRedirects: false,
      ),
    );
    final data = response.data?['data'];
    if (data is! Map<String, dynamic> ||
        data[platform.name] is! Map<String, dynamic>) {
      throw const FormatException('Invalid app update response.');
    }
    return AppUpdatePolicy.fromJson(
      data[platform.name] as Map<String, dynamic>,
      platform,
    );
  }

  void close() => _client?.close(force: true);
}

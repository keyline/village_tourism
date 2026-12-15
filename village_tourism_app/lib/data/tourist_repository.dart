import 'package:dio/dio.dart';

import '../providers/connection_provider.dart';

import '../models/tourist_profile.dart';
import '../service/api_client.dart';

class TouristRepository {
  TouristRepository({this._client, this._connection});
  final ConnectionProvider? _connection;
  Dio? _client;
  Dio get _dio => _client ??= createApiClient(connection: _connection);
  Options _authorized(String token) =>
      Options(headers: {'Authorization': 'Bearer $token'});

  Future<Map<String, dynamic>> requestCode(String email) async {
    final response = await _dio.post<Map<String, dynamic>>(
      'tourist/otp',
      data: {'email': email},
    );
    return response.data!['data'] as Map<String, dynamic>;
  }

  Future<({String token, TouristProfile profile})> verifyCode(
    String challenge,
    String code,
  ) async {
    final response = await _dio.post<Map<String, dynamic>>(
      'tourist/otp/verify',
      data: {'challenge_id': challenge, 'code': code},
    );
    final data = response.data!['data'] as Map<String, dynamic>;
    return (
      token: data['token'] as String,
      profile: TouristProfile.fromJson(data['profile'] as Map<String, dynamic>),
    );
  }

  Future<TouristProfile> fetchProfile(String token) async {
    final response = await _dio.get<Map<String, dynamic>>(
      'tourist/me',
      options: _authorized(token),
    );
    return TouristProfile.fromJson(
      response.data!['data'] as Map<String, dynamic>,
    );
  }

  Future<TouristProfile> updateProfile(
    String token, {
    required String name,
    required String phone,
    required String address,
    required int version,
  }) async {
    final response = await _dio.put<Map<String, dynamic>>(
      'tourist/me',
      options: _authorized(token),
      data: {
        'name': name,
        'phone': phone,
        'address': address,
        'version': version,
      },
    );
    return TouristProfile.fromJson(
      response.data!['data'] as Map<String, dynamic>,
    );
  }

  Future<void> signOut(String token) async {
    await _dio.delete<void>('tourist/session', options: _authorized(token));
  }

  void close() => _client?.close(force: true);
}

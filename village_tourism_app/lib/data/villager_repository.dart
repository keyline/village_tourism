import 'package:dio/dio.dart';

import '../models/villager_application.dart';
import '../models/villager_auth.dart';
import '../models/villager_registration.dart';
import '../models/villager_registration_options.dart';
import '../service/api_client.dart';
import '../service/api_endpoints.dart';

class VillagerRepository {
  VillagerRepository({this._client});

  Dio? _client;
  Dio get _dio => _client ??= createApiClient();
  Options _authorized(String token) =>
      Options(headers: {'Authorization': 'Bearer $token'});

  Future<VillagerOtpChallenge> requestCode(String phone) async {
    final response = await _dio.post<Map<String, dynamic>>(
      ApiEndpoints.villagerOtp,
      data: {'phone': phone},
    );
    return VillagerOtpChallenge.fromJson(
      response.data!['data'] as Map<String, dynamic>,
    );
  }

  Future<({String token, VillagerSession session})> verifyCode(
    String challengeId,
    String code,
  ) async {
    final response = await _dio.post<Map<String, dynamic>>(
      ApiEndpoints.villagerVerifyOtp,
      data: {'challenge_id': challengeId, 'code': code},
    );
    final data = response.data!['data'] as Map<String, dynamic>;
    return (
      token: data['token'] as String,
      session: VillagerSession.fromJson(data),
    );
  }

  Future<VillagerSession> fetchSession(String token) async {
    final response = await _dio.get<Map<String, dynamic>>(
      ApiEndpoints.villagerMe,
      options: _authorized(token),
    );
    return VillagerSession.fromJson(
      response.data!['data'] as Map<String, dynamic>,
    );
  }

  Future<VillagerApplication> submitRegistration(
    String token,
    VillagerRegistration registration,
    int submissionVersion,
  ) async {
    final response = await _dio.post<Map<String, dynamic>>(
      ApiEndpoints.villagerApplication,
      options: _authorized(token),
      data: {
        'first_name': registration.firstName.trim(),
        'last_name': registration.lastName.trim(),
        'state_id': registration.village.stateId,
        'district_id': registration.village.districtId,
        'village_ids': registration.villages
            .map((village) => int.parse(village.id))
            .toList(),
        'villager_type': registration.villagerType,
        if (registration.guideType.isNotEmpty)
          'guide_type': registration.guideType,
        if (registration.otherType.trim().isNotEmpty)
          'other_type': registration.otherType.trim(),
        'submission_version': submissionVersion,
      },
    );
    return VillagerApplication.fromJson(
      response.data!['data'] as Map<String, dynamic>,
    );
  }

  Future<VillagerRegistrationOptions> fetchRegistrationOptions(
    String token,
  ) async {
    final response = await _dio.get<Map<String, dynamic>>(
      ApiEndpoints.villagerRegistrationOptions,
      options: _authorized(token),
    );
    return VillagerRegistrationOptions.fromJson(
      response.data!['data'] as Map<String, dynamic>,
    );
  }

  Future<void> signOut(String token) async {
    await _dio.delete<Map<String, dynamic>>(
      ApiEndpoints.villagerSession,
      options: _authorized(token),
    );
  }

  void close() => _client?.close(force: true);
}

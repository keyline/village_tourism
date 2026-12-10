import 'package:dio/dio.dart';
import 'package:setu/data/tourist_repository.dart';
import 'package:setu/models/tourist_profile.dart';
import 'package:setu/providers/tourist_session_provider.dart';
import 'package:setu/service/villager_session_store.dart';

class FakeTouristRepository extends TouristRepository {
  final Map<String, TouristProfile> profiles = {};
  final Map<String, String> tokens = {};
  final Map<String, String> challenges = {};
  final List<String> revoked = [];
  Future<Map<String, dynamic>> Function(String)? requester;
  Future<({String token, TouristProfile profile})> Function(String, String)?
  verifier;
  Future<TouristProfile> Function(String)? loader;
  Future<TouristProfile> Function(String, String, String, String, int)? saver;
  int _next = 1;

  DioException failure(int status, String message) => DioException(
    requestOptions: RequestOptions(),
    response: Response(
      requestOptions: RequestOptions(),
      statusCode: status,
      data: {'message': message},
    ),
  );

  @override
  Future<Map<String, dynamic>> requestCode(String email) async {
    if (requester != null) return requester!(email);
    final id = 'challenge-${_next++}';
    challenges[id] = email;
    return {
      'challenge_id': id,
      'local_code': '123456',
      'expires_in': 300,
      'resend_after': 30,
    };
  }

  @override
  Future<({String token, TouristProfile profile})> verifyCode(
    String challenge,
    String code,
  ) async {
    if (verifier != null) return verifier!(challenge, code);
    final email = challenges[challenge];
    if (email == null || code != '123456') {
      throw failure(422, 'Incorrect code. Please try again.');
    }
    challenges.remove(challenge);
    final profile = profiles.putIfAbsent(
      email,
      () => TouristProfile(id: _next++, email: email),
    );
    final token = 'token-${_next++}';
    tokens[token] = email;
    return (token: token, profile: profile);
  }

  @override
  Future<TouristProfile> fetchProfile(String token) async {
    if (loader != null) return loader!(token);
    final email = tokens[token];
    if (email == null) throw failure(401, 'Please sign in again.');
    return profiles[email]!;
  }

  @override
  Future<TouristProfile> updateProfile(
    String token, {
    required String name,
    required String phone,
    required String address,
    required int version,
  }) async {
    if (saver != null) return saver!(token, name, phone, address, version);
    final old = await fetchProfile(token);
    if (old.version != version) {
      throw failure(409, 'Your profile has changed. Refresh it and try again.');
    }
    final profile = TouristProfile(
      id: old.id,
      email: old.email,
      name: name,
      phone: phone,
      address: address,
      version: version + 1,
    );
    profiles[old.email] = profile;
    return profile;
  }

  @override
  Future<void> signOut(String token) async {
    revoked.add(token);
    tokens.remove(token);
  }
}

TouristSessionProvider testTouristProvider({
  DateTime Function()? now,
  FakeTouristRepository? repository,
  VillagerSessionStore? sessionStore,
}) => TouristSessionProvider(
  repository: repository ?? FakeTouristRepository(),
  now: now,
  sessionStore: sessionStore,
);

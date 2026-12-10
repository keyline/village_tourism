import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:setu/data/tourist_repository.dart';

void main() {
  test('tourist authentication and profile calls use their API endpoints and bearer token', () async {
    final client = Dio(BaseOptions(baseUrl: 'https://example.test/api/v1/'));
    final repository = TouristRepository(client: client);
    addTearDown(repository.close);
    final calls = <RequestOptions>[];
    final profile = {
      'id': 7,
      'email': 'traveller@example.com',
      'name': 'Mira',
      'phone': '',
      'address': 'Kolkata',
      'version': 2,
    };
    client.interceptors.add(
      InterceptorsWrapper(
        onRequest: (request, handler) {
          calls.add(request);
          final Object body;
          if (request.path == 'tourist/otp') {
            body = {
              'challenge_id': 'challenge',
              'expires_in': 300,
              'resend_after': 30,
            };
          } else if (request.path == 'tourist/otp/verify') {
            body = {'token': 'secret-token', 'profile': profile};
          } else {
            expect(request.headers['Authorization'], 'Bearer secret-token');
            body = profile;
          }
          handler.resolve(
            Response(
              requestOptions: request,
              data: {'data': body},
              statusCode: 200,
            ),
          );
        },
      ),
    );
    final challenge = await repository.requestCode('traveller@example.com');
    expect(challenge['challenge_id'], 'challenge');
    final session = await repository.verifyCode('challenge', '654321');
    expect(session.profile.id, 7);
    expect(session.token, 'secret-token');
    expect((await repository.fetchProfile(session.token)).address, 'Kolkata');
    await repository.updateProfile(
      session.token,
      name: 'Mira',
      phone: '',
      address: 'Kolkata',
      version: 1,
    );
    await repository.signOut(session.token);
    expect(calls.map((call) => call.method), [
      'POST',
      'POST',
      'GET',
      'PUT',
      'DELETE',
    ]);
    expect(calls[0].data, {'email': 'traveller@example.com'});
    expect(calls[1].data, {'challenge_id': 'challenge', 'code': '654321'});
    expect(calls[3].data, {
      'name': 'Mira',
      'phone': '',
      'address': 'Kolkata',
      'version': 1,
    });
    expect(calls[4].path, 'tourist/session');
  });
}

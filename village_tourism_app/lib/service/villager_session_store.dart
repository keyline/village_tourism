import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class VillagerSessionStore {
  VillagerSessionStore({FlutterSecureStorage? storage})
    : _storage =
          storage ??
          const FlutterSecureStorage(
            iOptions: IOSOptions(
              accessibility: KeychainAccessibility.unlocked_this_device,
            ),
            mOptions: MacOsOptions(usesDataProtectionKeychain: false),
          );

  static const tokenKey = 'setu.villager.access_token';
  final FlutterSecureStorage _storage;
  Future<void> _pending = Future.value();

  Future<String?> readToken() => _enqueue(() => _storage.read(key: tokenKey));
  Future<void> writeToken(String token) =>
      _enqueue(() => _storage.write(key: tokenKey, value: token));
  Future<void> clear() => _enqueue(() => _storage.delete(key: tokenKey));
  Future<void> clearIfMatches(String token) => _enqueue(() async {
    if (await _storage.read(key: tokenKey) == token) {
      await _storage.delete(key: tokenKey);
    }
  });

  // Serialize writes so signing out during a save cannot leave a token behind.
  Future<T> _enqueue<T>(Future<T> Function() action) {
    final result = _pending.then((_) => action());
    _pending = result.then<void>((_) {}, onError: (Object _, StackTrace _) {});
    return result;
  }
}

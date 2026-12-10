import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class VillagerSessionStore {
  VillagerSessionStore({FlutterSecureStorage? storage, this.key = tokenKey})
    : _storage =
          storage ??
          const FlutterSecureStorage(
            iOptions: IOSOptions(
              accessibility: KeychainAccessibility.unlocked_this_device,
            ),
            mOptions: MacOsOptions(usesDataProtectionKeychain: false),
          );

  static const tokenKey = 'setu.villager.access_token';
  final String key;
  final FlutterSecureStorage _storage;
  Future<void> _pending = Future.value();

  Future<String?> readToken() => _enqueue(() => _storage.read(key: key));
  Future<void> writeToken(String token) =>
      _enqueue(() => _storage.write(key: key, value: token));
  Future<void> clear() => _enqueue(() => _storage.delete(key: key));
  Future<void> clearIfMatches(String token) => _enqueue(() async {
    if (await _storage.read(key: key) == token) {
      await _storage.delete(key: key);
    }
  });

  // Serialize writes so signing out during a save cannot leave a token behind.
  Future<T> _enqueue<T>(Future<T> Function() action) {
    final result = _pending.then((_) => action());
    _pending = result.then<void>((_) {}, onError: (Object _, StackTrace _) {});
    return result;
  }
}

abstract class PushMessaging {
  Stream<String> get registrations;
  Stream<Map<String, dynamic>> get openedMessages;
  Future<Map<String, dynamic>?> initialMessage();
  Future<bool> register();
  Future<void> unregister();
  String get platform;
}

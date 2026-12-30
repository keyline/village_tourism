typedef ForegroundPushMessage = ({
  String title,
  String body,
  Map<String, dynamic> data,
});

abstract class PushMessaging {
  Stream<String> get registrations;
  Stream<Map<String, dynamic>> get openedMessages;
  Stream<ForegroundPushMessage> get foregroundMessages;
  Future<void> showForeground(ForegroundPushMessage message);
  Future<void> clearForeground();
  Future<Map<String, dynamic>?> initialMessage();
  Future<bool> register();
  Future<void> unregister();
  String get platform;
}

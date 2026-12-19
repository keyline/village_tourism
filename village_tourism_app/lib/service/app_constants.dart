abstract final class AppConstants {
  // static const baseUrl = String.fromEnvironment('API_BASE_URL');
  static const baseUrl = 'https://setu.keylines.net.in/api/v1/';
  static const androidLocalBaseUrl = 'http://10.0.2.2/village_tourism/api/v1/';
  static const localBaseUrl = 'http://127.0.0.1/village_tourism/api/v1/';

  static const connectTimeout = Duration(seconds: 10);
  static const receiveTimeout = Duration(seconds: 15);
  static const uploadTimeout = Duration(minutes: 2);
  static const sendTimeout = Duration(seconds: 15);
}

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../providers/connection_provider.dart';
import 'app_constants.dart';
import 'connection_interceptor.dart';

Dio createApiClient({String? baseUrl, ConnectionProvider? connection}) {
  const configuredUrl = AppConstants.baseUrl;
  if (kReleaseMode && baseUrl == null && configuredUrl.isEmpty) {
    throw StateError('Configure API_BASE_URL for release builds.');
  }
  final localUrl = !kIsWeb && defaultTargetPlatform == TargetPlatform.android
      ? AppConstants.androidLocalBaseUrl
      : AppConstants.localBaseUrl;
  final url = baseUrl ?? (configuredUrl.isEmpty ? localUrl : configuredUrl);
  final uri = Uri.tryParse(url);
  if (uri == null ||
      uri.host.isEmpty ||
      !['http', 'https'].contains(uri.scheme) ||
      (kReleaseMode && uri.scheme != 'https')) {
    throw ArgumentError(
      'API_BASE_URL must be a valid API URL; releases require HTTPS.',
    );
  }
  final client = Dio(
    BaseOptions(
      baseUrl: url.endsWith('/') ? url : '$url/',
      connectTimeout: AppConstants.connectTimeout,
      receiveTimeout: AppConstants.receiveTimeout,
      sendTimeout: AppConstants.sendTimeout,
      headers: {'Accept': 'application/json'},
    ),
  );
  if (connection != null) {
    client.interceptors.add(ConnectionInterceptor(connection, client));
  }
  return client;
}

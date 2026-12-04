import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import 'app_constants.dart';

Dio createApiClient({String? baseUrl}) {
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
  return Dio(
    BaseOptions(
      baseUrl: url.endsWith('/') ? url : '$url/',
      connectTimeout: AppConstants.connectTimeout,
      receiveTimeout: AppConstants.receiveTimeout,
      sendTimeout: AppConstants.sendTimeout,
      headers: {'Accept': 'application/json'},
    ),
  );
}

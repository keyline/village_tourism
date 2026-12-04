import 'package:dio/dio.dart';

String apiErrorMessage(Object error) {
  if (error is DioException) {
    final data = error.response?.data;
    if (data is Map) {
      final errors = data['errors'];
      if (errors is Map && errors.isNotEmpty) {
        final messages = errors.values.first;
        if (messages is List &&
            messages.isNotEmpty &&
            messages.first is String) {
          return messages.first as String;
        }
      }
      if ([401, 403, 409, 422, 429, 503].contains(error.response?.statusCode) &&
          data['message'] is String) {
        return data['message'] as String;
      }
    }
    return error.response == null
        ? 'Could not connect. Check your connection and try again.'
        : 'Something went wrong. Please try again.';
  }
  return 'Could not load your account. Please try again.';
}

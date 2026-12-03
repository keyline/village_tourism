import 'package:flutter/foundation.dart';

@immutable
class AppNotification {
  const AppNotification({
    required this.id,
    required this.title,
    required this.message,
    required this.date,
    required this.route,
    this.parameters = const {},
  });
  final String id;
  final String title;
  final String message;
  final DateTime date;
  final String route;
  final Map<String, String> parameters;
}

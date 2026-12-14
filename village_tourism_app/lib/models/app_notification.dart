import 'package:flutter/foundation.dart';

import '../navigator/app_routes.dart';

@immutable
class AppNotification {
  const AppNotification({
    required this.id,
    required this.title,
    required this.message,
    required this.date,
    required this.route,
    this.parameters = const {},
    this.readAt,
  });

  final String id;
  final String title;
  final String message;
  final DateTime date;
  final String route;
  final Map<String, String> parameters;
  final DateTime? readAt;
  bool get isRead => readAt != null;

  AppNotification asRead(DateTime at) => AppNotification(
    id: id,
    title: title,
    message: message,
    date: date,
    route: route,
    parameters: parameters,
    readAt: readAt ?? at,
  );

  factory AppNotification.fromJson(
    Map<String, dynamic> json, {
    required bool host,
  }) {
    final id = json['id'];
    final title = json['title'];
    final message = json['message'];
    final target = json['target'];
    final created = json['created_at'];
    final read = json['read_at'];
    if (id is! String ||
        !RegExp(
          r'^[a-fA-F0-9]{8}-[a-fA-F0-9]{4}-[a-fA-F0-9]{4}-[a-fA-F0-9]{4}-[a-fA-F0-9]{12}$',
        ).hasMatch(id) ||
        title is! String ||
        title.trim().isEmpty ||
        message is! String ||
        target is! Map<String, dynamic> ||
        created is! String ||
        DateTime.tryParse(created) == null ||
        (read != null &&
            (read is! String || DateTime.tryParse(read) == null))) {
      throw const FormatException('Invalid notification.');
    }
    final kind = json['kind'];
    final targetId = target['id'];
    if (kind != 'application-reviewed' && (targetId is! int || targetId <= 0)) {
      throw const FormatException('Invalid notification target.');
    }
    final module = target['module'];
    final (route, parameters) = switch ((host, kind)) {
      (true, 'enquiry-received') => (
        AppRoutes.villagerEnquiryDetails,
        {'enquiryId': '$targetId'},
      ),
      (false, 'enquiry-replied') => (
        AppRoutes.enquiryDetails,
        {'enquiryId': '$targetId'},
      ),
      (true, 'listing-reviewed')
          when const [
            'tours',
            'attractions',
            'events',
            'accommodations',
            'offerings',
            'local-businesses',
          ].contains(module) =>
        (
          AppRoutes.villagerViewContent,
          {'module': module as String, 'contentId': '$targetId'},
        ),
      (true, 'application-reviewed') => (
        AppRoutes.villagerApproval,
        <String, String>{},
      ),
      _ => throw const FormatException('Invalid notification destination.'),
    };
    return AppNotification(
      id: id,
      title: title,
      message: message,
      date: DateTime.parse(created),
      readAt: read == null ? null : DateTime.parse(read as String),
      route: route,
      parameters: Map.unmodifiable(parameters),
    );
  }
}

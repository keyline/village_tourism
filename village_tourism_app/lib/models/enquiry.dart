import 'package:flutter/foundation.dart';

import 'tourist_listing.dart';

@immutable
class Enquiry {
  const Enquiry({
    required this.id,
    required this.reference,
    required this.module,
    required this.contentId,
    required this.listingName,
    required this.location,
    required this.name,
    required this.email,
    required this.phone,
    required this.message,
    required this.createdAt,
    this.status = 'pending',
    this.reply,
    this.currentListingName,
    this.listingAvailable,
  });

  factory Enquiry.fromJson(Map<String, dynamic> json) {
    final listing = json['listing'] as Map;
    final id = json['id'] as int;
    final contentId = listing['id'] as int;
    final module = listing['module'] as String;
    final status = json['status'] as String;
    if (id <= 0 ||
        contentId <= 0 ||
        !touristListingModules.containsKey(module) ||
        !['pending', 'replied'].contains(status)) {
      throw const FormatException('Invalid enquiry.');
    }
    return Enquiry(
      id: id,
      reference: json['reference'] as String,
      module: module,
      contentId: contentId,
      listingName: listing['name'] as String,
      currentListingName: listing['current_name'] as String?,
      listingAvailable: listing['available'] as bool?,
      location: listing['location'] as String,
      name: json['name'] as String,
      email: json['email'] as String,
      phone: json['phone'] as String? ?? '',
      message: json['message'] as String,
      status: status,
      reply: json['reply'] == null
          ? null
          : EnquiryReply.fromJson(json['reply'] as Map<String, dynamic>),
      createdAt: DateTime.parse(json['created_at'] as String).toLocal(),
    );
  }

  final int id;
  final String reference;
  final String module;
  final int contentId;
  final String listingName;
  final String? currentListingName;
  final bool? listingAvailable;
  String get displayListingName => currentListingName ?? listingName;
  bool get listingRenamed =>
      currentListingName != null && currentListingName != listingName;
  final String location;
  final String name;
  final String email;
  final String phone;
  final String message;
  final String status;
  final EnquiryReply? reply;
  final DateTime createdAt;
  String get statusLabel =>
      status == 'pending' ? 'Awaiting response' : 'Replied';
}

@immutable
class EnquiryReply {
  const EnquiryReply({
    required this.message,
    required this.name,
    required this.repliedAt,
  });

  factory EnquiryReply.fromJson(Map<String, dynamic> json) => EnquiryReply(
    message: json['message'] as String,
    name: json['name'] as String,
    repliedAt: DateTime.parse(json['replied_at'] as String).toLocal(),
  );

  final String message;
  final String name;
  final DateTime repliedAt;
}

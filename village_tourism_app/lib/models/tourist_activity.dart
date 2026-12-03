import 'package:flutter/foundation.dart';

import 'listing.dart';
import 'tourist_profile.dart';

enum ActivityStatus {
  registered('Registered', 'Your event registration has been recorded.'),
  pending(
    'Awaiting response',
    'Your enquiry is awaiting the host\'s attention.',
  ),
  replied('Replied', 'The host has replied to your enquiry.');

  const ActivityStatus(this.label, this.description);
  final String label;
  final String description;
}

@immutable
class TouristActivity {
  const TouristActivity({
    required this.id,
    required this.email,
    required this.name,
    required this.phone,
    required this.listing,
    required this.createdAt,
    this.message = '',
    this.hostReply = '',
    this.repliedAt,
    this.isSample = false,
  });

  final String id;
  final String email;
  final String name;
  final String phone;
  final Listing listing;
  final DateTime createdAt;
  final String message;
  final String hostReply;
  final DateTime? repliedAt;
  final bool isSample;
  bool get isEvent => listing.type == ListingType.event;
  bool get hasReply => !isEvent && hostReply.trim().isNotEmpty;
  ActivityStatus get status => isEvent
      ? ActivityStatus.registered
      : hasReply
      ? ActivityStatus.replied
      : ActivityStatus.pending;
  String get kindLabel => isEvent ? 'Event registration' : 'Enquiry';

  static String? validateName(String? value) => (value?.trim().isEmpty ?? true)
      ? 'Enter your name so the host knows who you are.'
      : TouristProfile.validateName(value);

  static String? validateMessage(String? value) {
    final message = value?.trim() ?? '';
    if (message.length < 10) return 'Please add at least 10 characters.';
    if (message.length > 1000) {
      return 'Keep your enquiry within 1,000 characters.';
    }
    return null;
  }
}

import 'package:flutter/foundation.dart';

import '../data/demo_tourist_activities.dart';
import '../models/listing.dart';
import '../models/tourist_activity.dart';
import '../models/tourist_profile.dart';
import 'tourist_session_provider.dart';

class TouristActivityProvider extends ChangeNotifier {
  TouristActivityProvider(
    this._session, {
    DateTime Function()? now,
    Iterable<TouristActivity> initialActivities = const [],
  }) : _now = now ?? DateTime.now,
       _activities = List.of(initialActivities) {
    _session.addListener(notifyListeners);
  }

  // shortcut: Requests stay in memory; replace with authenticated API storage before release.
  final TouristSessionProvider _session;
  final DateTime Function() _now;
  final List<TouristActivity> _activities;
  int _nextId = 1;

  List<TouristActivity> get activities => List.unmodifiable(
    _activities.where((item) => item.email == _session.profile?.email),
  );

  TouristActivity? activityById(String? id) =>
      activities.where((item) => item.id == id).firstOrNull;

  List<TouristActivity> receivedFor(Set<String> listingIds) =>
      List.unmodifiable(
        _activities.where(
          (item) => !item.isSample && listingIds.contains(item.listing.id),
        ),
      );

  String? replyTo(String id, String reply, {required Set<String> listingIds}) {
    final index = _activities.indexWhere(
      (item) =>
          item.id == id &&
          !item.isSample &&
          listingIds.contains(item.listing.id),
    );
    if (index < 0) return 'This enquiry is unavailable.';
    final item = _activities[index];
    if (item.isEvent || item.hasReply) {
      return 'This request cannot receive another reply.';
    }
    if (reply.trim().isEmpty || reply.trim().length > 2000) {
      return 'Use 1 to 2,000 characters for your reply.';
    }
    _activities[index] = TouristActivity(
      id: item.id,
      email: item.email,
      name: item.name,
      phone: item.phone,
      listing: item.listing,
      createdAt: item.createdAt,
      message: item.message,
      hostReply: reply.trim(),
      repliedAt: _now(),
    );
    notifyListeners();
    return null;
  }

  TouristActivity? registrationFor(Listing listing) => activities
      .where(
        (item) =>
            !item.isSample && item.isEvent && item.listing.id == listing.id,
      )
      .firstOrNull;

  bool registrationOpen(Listing listing) =>
      listing.type == ListingType.event &&
      listing.eventDate != null &&
      _now().isBefore(listing.eventDate!);

  ({TouristActivity? activity, String? error}) submit({
    required Listing listing,
    required String name,
    required String phone,
    String message = '',
  }) {
    final profile = _session.profile;
    if (profile == null) return (activity: null, error: 'Sign in to continue.');
    final error =
        TouristActivity.validateName(name) ??
        TouristProfile.validatePhone(phone) ??
        (listing.type == ListingType.event
            ? null
            : TouristActivity.validateMessage(message));
    if (error != null) return (activity: null, error: error);
    if (listing.type == ListingType.event) {
      final existing = registrationFor(listing);
      if (existing != null) return (activity: existing, error: null);
      if (!registrationOpen(listing)) {
        return (
          activity: null,
          error: 'Registration for this event is closed.',
        );
      }
    }
    final activity = TouristActivity(
      id: 'SETU-${(_nextId++).toString().padLeft(4, '0')}',
      email: profile.email,
      name: name.trim(),
      phone: phone.trim(),
      listing: listing,
      createdAt: _now(),
      message: listing.type == ListingType.event ? '' : message.trim(),
    );
    _activities.insert(0, activity);
    _session.updateProfile(name: name, phone: phone);
    return (activity: activity, error: null);
  }

  void loadSamples() {
    final profile = _session.profile;
    if (profile == null || activities.any((item) => item.isSample)) return;
    _activities.addAll(sampleActivities(profile, _now()));
    notifyListeners();
  }

  @override
  void dispose() {
    _session.removeListener(notifyListeners);
    super.dispose();
  }
}

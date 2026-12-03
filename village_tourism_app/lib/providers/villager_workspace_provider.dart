import 'package:flutter/foundation.dart';

import '../data/demo_listings.dart';
import '../models/listing.dart';
import '../models/tourist_activity.dart';
import '../models/villager_listing.dart';
import 'tourist_activity_provider.dart';
import 'villager_onboarding_provider.dart';

class VillagerWorkspaceProvider extends ChangeNotifier {
  VillagerWorkspaceProvider(
    this._session,
    this._activities, {
    Iterable<VillagerListing> initialListings = const [],
    DateTime Function()? now,
  }) : _listings = List.of(initialListings),
       _now = now ?? DateTime.now {
    _session.addListener(notifyListeners);
    _activities.addListener(notifyListeners);
  }

  // shortcut: Listings and replies use demo memory; enforce ownership and approval on the API before release.
  final VillagerOnboardingProvider _session;
  final TouristActivityProvider _activities;
  final List<VillagerListing> _listings;
  final DateTime Function() _now;
  int _nextId = 1;
  bool get canManage => _session.isApproved;

  List<VillagerListing> get listings => canManage
      ? List.unmodifiable(
          _listings
              .where((item) => item.ownerPhone == _session.verifiedPhone)
              .toList()
            ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt)),
        )
      : const [];
  VillagerListing? listingById(String? id) =>
      listings.where((item) => item.listing.id == id).firstOrNull;
  Set<String> get _ownedIds => listings.map((item) => item.listing.id).toSet();
  List<TouristActivity> get received => canManage
      ? (_activities.receivedFor(_ownedIds).toList()
          ..sort((a, b) => b.createdAt.compareTo(a.createdAt)))
      : const [];
  TouristActivity? requestById(String? id) =>
      received.where((item) => item.id == id).firstOrNull;

  List<Listing> get publicListings {
    final managedIds = _listings.map((item) => item.listing.id).toSet();
    return List.unmodifiable([
      for (final listing in demoListings)
        if (!managedIds.contains(listing.id))
          listing
        else
          ..._listings
              .where(
                (item) =>
                    item.listing.id == listing.id &&
                    item.status == ListingApprovalStatus.approved &&
                    _session.isProfileApproved(item.ownerPhone),
              )
              .map((item) => item.listing),
      ..._listings
          .where(
            (item) =>
                !demoListings.any((base) => base.id == item.listing.id) &&
                item.status == ListingApprovalStatus.approved &&
                _session.isProfileApproved(item.ownerPhone),
          )
          .map((item) => item.listing),
    ]);
  }

  ({VillagerListing? item, String? error}) submit(
    Listing details, {
    String? id,
  }) {
    if (!canManage) {
      return (
        item: null,
        error: 'Your villager profile must be approved first.',
      );
    }
    final original = listingById(id);
    if (id != null &&
        (original == null ||
            original.status == ListingApprovalStatus.retired)) {
      return (item: null, error: 'This listing cannot be edited.');
    }
    final registration = _session.application!.registration;
    if (original != null && original.listing.type != details.type) {
      return (item: null, error: 'Create a new listing to use another type.');
    }
    final error = VillagerListing.validateSubmission(
      details,
      registration,
      _now(),
    );
    if (error != null) return (item: null, error: error);
    String listingId = id ?? 'VILLAGER-${_nextId++}';
    while (id == null &&
        _listings.any((item) => item.listing.id == listingId)) {
      listingId = 'VILLAGER-${_nextId++}';
    }
    final listing = Listing(
      id: listingId,
      title: details.title.trim(),
      type: details.type,
      category: details.category,
      village: registration.village,
      image: details.image,
      additionalImages: List.unmodifiable(details.additionalImages),
      price: details.price,
      priceUnit: details.priceUnit,
      host: registration.name,
      description: details.description.trim(),
      hostDescription: original?.listing.hostDescription ?? '',
      distanceKm: original?.listing.distanceKm ?? 0,
      eventDate: details.type == ListingType.event ? details.eventDate : null,
      eventEndDate: details.type == ListingType.event
          ? details.eventEndDate
          : null,
      eventVenue: details.type == ListingType.event
          ? details.eventVenue.trim()
          : '',
    );
    final saved = VillagerListing(
      ownerPhone: _session.verifiedPhone!,
      listing: listing,
      status: ListingApprovalStatus.pending,
      updatedAt: _now(),
    );
    _listings.removeWhere((item) => item.listing.id == id);
    _listings.insert(0, saved);
    notifyListeners();
    return (item: saved, error: null);
  }

  String? retire(String id) {
    final original = listingById(id);
    if (!canManage || original == null) return 'This listing is unavailable.';
    if (original.status == ListingApprovalStatus.retired) {
      return 'This listing is already retired.';
    }
    final index = _listings.indexOf(original);
    _listings[index] = VillagerListing(
      ownerPhone: original.ownerPhone,
      listing: original.listing,
      status: ListingApprovalStatus.retired,
      updatedAt: _now(),
    );
    notifyListeners();
    return null;
  }

  String? reply(String id, String message) {
    if (!canManage) return 'Your villager profile must be approved first.';
    return _activities.replyTo(id, message, listingIds: _ownedIds);
  }

  @override
  void dispose() {
    _session.removeListener(notifyListeners);
    _activities.removeListener(notifyListeners);
    super.dispose();
  }
}

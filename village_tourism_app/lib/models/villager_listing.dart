import 'package:flutter/foundation.dart';

import 'listing.dart';
import 'listing_photo.dart';
import 'tourism_state.dart';
import 'village.dart';
import 'villager_registration.dart';
import '../data/listing_editor_options.dart';

enum ListingApprovalStatus {
  pending(
    'Pending review',
    'Hidden until the SETU team approves this listing.',
  ),
  approved(
    'Approved',
    'Visible to travellers. Edits will need approval again.',
  ),
  rejected(
    'Changes required',
    'Update the details and submit for review again.',
  ),
  retired(
    'Inactive',
    'Hidden from travellers. Existing requests are kept. Reactivation needs review.',
  );

  const ListingApprovalStatus(this.label, this.description);
  final String label;
  final String description;
}

@immutable
class VillagerListing {
  const VillagerListing({
    required this.ownerPhone,
    required this.listing,
    required this.status,
    required this.updatedAt,
    this.submissionVersion = 1,
    this.rejectionReason = '',
  });

  factory VillagerListing.fromJson(
    Map<String, dynamic> json, {
    required String ownerPhone,
  }) {
    final village = json['village'] as Map<String, dynamic>;
    final name = village['state'] as String;
    final category = json['category'] as Map<String, dynamic>;
    final photos = (json['photos'] as List).cast<String>();
    final state = TourismState.fromJson({
      'id': name.toLowerCase().replaceAll(' ', '-'),
      'name': name,
    });
    return VillagerListing(
      ownerPhone: ownerPhone,
      status: ListingApprovalStatus.values.byName(json['status'] as String),
      updatedAt: DateTime.parse(json['updated_at'] as String).toLocal(),
      submissionVersion: json['submission_version'] as int,
      rejectionReason: json['rejection_reason'] as String? ?? '',
      listing: Listing(
        id: '${json['id']}',
        title: json['title'] as String,
        type: ListingType.values.byName(json['type'] as String),
        category: category['name'] as String,
        categoryId: category['id'] as int,
        village: Village.fromJson(village, state: state),
        image: photos.first,
        additionalImages: photos.skip(1).toList(),
        price: json['price'] as int,
        priceUnit: json['price_unit'] as String,
        host: json['host'] as String,
        description: json['description'] as String,
        distanceKm: 0,
        eventDate: json['event_date'] == null
            ? null
            : DateTime.parse(json['event_date'] as String).toLocal(),
        eventEndDate: json['event_end_date'] == null
            ? null
            : DateTime.parse(json['event_end_date'] as String).toLocal(),
        eventVenue: json['event_venue'] as String? ?? '',
      ),
    );
  }

  final int submissionVersion;
  final String ownerPhone;
  final Listing listing;
  final ListingApprovalStatus status;
  final DateTime updatedAt;
  final String rejectionReason;

  static String? validateSubmission(
    Listing details,
    VillagerRegistration registration,
    DateTime now,
  ) {
    final error =
        validateTitle(details.title) ??
        validateDescription(details.description) ??
        validatePrice(details.price.toString());
    if (error != null) return error;
    if (details.category.trim().isEmpty ||
        !listingPriceUnits[details.type]!.contains(details.priceUnit)) {
      return 'Select a valid category and price unit.';
    }
    if (details.village.id != registration.village?.id ||
        details.village.state.id != registration.village?.state.id) {
      return 'Use the village from your approved profile.';
    }
    if (details.photos.isEmpty ||
        details.photos.length > 4 ||
        details.photos.toSet().length != details.photos.length ||
        details.photos.any((image) => !ListingPhoto.isValid(image))) {
      return 'Select 1 to 4 different photos.';
    }
    if (details.type == ListingType.event) {
      final venueError = validateVenue(details.eventVenue);
      if (venueError != null) return venueError;
      if (details.eventDate == null || !details.eventDate!.isAfter(now)) {
        return 'Choose a future event date and time.';
      }
      if (details.eventEndDate != null &&
          !details.eventEndDate!.isAfter(details.eventDate!)) {
        return 'The end must be after the event start.';
      }
    }
    return null;
  }

  static String? validateTitle(String? value) {
    final length = value?.trim().length ?? 0;
    return length < 3 || length > 80
        ? 'Use 3 to 80 characters for the title.'
        : null;
  }

  static String? validateDescription(String? value) {
    final length = value?.trim().length ?? 0;
    return length < 20 || length > 2000
        ? 'Use 20 to 2,000 characters for the description.'
        : null;
  }

  static String? validatePrice(String? value) {
    final price = int.tryParse(value?.trim() ?? '');
    return price == null || price < 0 || price > 10000000
        ? 'Enter a whole amount from 0 to 1,00,00,000.'
        : null;
  }

  static String? validateVenue(String? value) {
    final length = value?.trim().length ?? 0;
    return length < 5 || length > 160
        ? 'Use 5 to 160 characters for the event location.'
        : null;
  }
}

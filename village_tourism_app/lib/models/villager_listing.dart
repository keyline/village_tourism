import 'package:flutter/foundation.dart';

import 'listing.dart';
import 'listing_photo.dart';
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
  retired('Retired', 'Hidden from travellers. Existing requests are kept.');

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
    this.rejectionReason = '',
  });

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
    if (!listingCategoryOptions[details.type]!.contains(details.category) ||
        !listingPriceUnits[details.type]!.contains(details.priceUnit)) {
      return 'Select a valid category and price unit.';
    }
    if (details.village.id != registration.village.id ||
        details.village.state.id != registration.village.state.id) {
      return 'Use the village from your approved profile.';
    }
    if (details.photos.length > 4 ||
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

import 'package:flutter/material.dart';

import '../../data/listing_editor_options.dart';
import '../../models/listing.dart';
import '../../models/listing_category.dart';
import '../../models/villager_registration.dart';

class ListingEditorValues {
  ListingEditorValues(Listing? listing, List<ListingCategory> categories)
    : title = TextEditingController(text: listing?.title),
      description = TextEditingController(text: listing?.description),
      price = TextEditingController(text: listing?.price.toString()),
      venue = TextEditingController(text: listing?.eventVenue),
      type = listing?.type ?? ListingType.product,
      category = categories
          .where(
            (item) =>
                (item.id == listing?.categoryId ||
                    item.name == listing?.category) &&
                item.supportsType(listing?.type ?? ListingType.product),
          )
          .firstOrNull
          ?.id
          .toString(),
      unit = listing?.priceUnit.isNotEmpty == true
          ? listing!.priceUnit
          : listingPriceUnits[listing?.type ?? ListingType.product]!.first,
      photos = listing?.photos ?? [],
      start = listing?.eventDate,
      end = listing?.eventEndDate;

  final TextEditingController title;
  final TextEditingController description;
  final TextEditingController price;
  final TextEditingController venue;
  ListingType type;
  String? category;
  String unit;
  List<String> photos;
  DateTime? start;
  DateTime? end;

  Listing toListing(
    VillagerRegistration registration,
    List<ListingCategory> categories,
  ) => Listing(
    id: '',
    title: title.text,
    type: type,
    category: categories.firstWhere((item) => '${item.id}' == category).name,
    categoryId: int.parse(category!),
    village: registration.village,
    image: photos.isEmpty ? '' : photos.first,
    additionalImages: photos.skip(1).toList(),
    price: int.parse(price.text.trim()),
    priceUnit: unit,
    host: registration.name,
    description: description.text,
    distanceKm: 0,
    eventDate: start,
    eventEndDate: end,
    eventVenue: venue.text,
  );

  void dispose() {
    for (final controller in [title, description, price, venue]) {
      controller.dispose();
    }
  }
}

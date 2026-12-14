import '../models/listing.dart';

const listingPriceUnits = {
  ListingType.event: ['person'],
  ListingType.product: ['piece', 'set', 'kg'],
  ListingType.service: ['person', 'group', 'session'],
  ListingType.accommodation: ['night'],
};

const listingSamplePhotos = {
  'assets/images/craft.jpg': 'Craft',
  'assets/images/music.jpg': 'Performance',
  'assets/images/stay.jpg': 'Accommodation',
  'assets/images/village.jpg': 'Village',
  'assets/images/nature.jpg': 'Nature',
  'assets/images/attraction_puri.webp': 'Coast',
};

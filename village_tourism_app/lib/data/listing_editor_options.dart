import '../models/listing.dart';

const listingCategoryOptions = {
  ListingType.event: ['Music & dance', 'Art & culture', 'Food & festivals'],
  ListingType.product: ['Handicrafts', 'Textiles', 'Local food'],
  ListingType.service: ['Village walks', 'Music & dance', 'Art & culture'],
  ListingType.accommodation: ['Homestays', 'Guesthouses'],
};

const listingPriceUnits = {
  ListingType.event: ['person'],
  ListingType.product: ['piece', 'set', 'kg'],
  ListingType.service: ['person', 'group', 'session'],
  ListingType.accommodation: ['night'],
};

const listingSamplePhotos = {
  'assets/images/craft.jpg': 'Craft',
  'assets/images/music.jpg': 'Performance',
  'assets/images/stay.jpg': 'Stay',
  'assets/images/village.jpg': 'Village',
  'assets/images/nature.jpg': 'Nature',
  'assets/images/attraction_puri.webp': 'Coast',
};

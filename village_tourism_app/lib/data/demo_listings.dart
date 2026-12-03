import '../models/listing.dart';
import '../models/tourism_state.dart';
import '../models/village.dart';
import 'demo_locations.dart';

final demoListings = List<Listing>.unmodifiable([
  const Listing(
    id: 'pipili-applique',
    additionalImages: [
      'assets/images/village.jpg',
      'assets/images/attraction_puri.webp',
    ],
    hostDescription: 'A community of local makers sharing the applique traditions of Pipili. Meet the artisans and learn about the stories behind their handmade fabric work.',
    title: 'Pipili applique, made by hand',
    type: ListingType.product,
    category: 'Handicrafts',
    village: pipiliVillage,
    image: 'assets/images/craft.jpg',
    price: 350,
    priceUnit: 'piece',
    host: 'Pipili Craft Collective',
    distanceKm: 3.2,
    description: 'Discover the colourful applique craft of Pipili, Odisha. Explore handmade fabric pieces and connect with the makers behind the stitches.',
  ),
  const Listing(
    id: 'homestay',
    additionalImages: ['assets/images/nature.jpg', 'assets/images/village.jpg'],
    hostDescription: 'Local families welcoming travellers into the everyday rhythms of Amadubi. Your hosts share village stories, home-style food and an introduction to the surrounding community.',
    title: 'A slower stay in Amadubi',
    type: ListingType.accommodation,
    category: 'Homestays',
    village: amadubiVillage,
    image: 'assets/images/stay.jpg',
    price: 1400,
    priceUnit: 'night',
    host: 'Amadubi Village Hosts',
    distanceKm: 8.5,
    description: 'Settle into village life in Amadubi, Jharkhand. Enjoy unhurried mornings, home-cooked meals and a warm welcome. Enquire with the host to plan your stay.',
  ),
  Listing(
    id: 'gotipua-evening',
    additionalImages: const [
      'assets/images/village.jpg',
      'assets/images/craft.jpg',
    ],
    hostDescription: 'Village performers keeping local dance and storytelling traditions alive. The collective brings together artists and neighbours for community cultural gatherings.',
    title: 'An evening of Gotipua dance',
    type: ListingType.event,
    category: 'Music & dance',
    village: raghurajpurVillage,
    image: 'assets/images/music.jpg',
    price: 0,
    priceUnit: '',
    host: 'Raghurajpur Cultural Collective',
    eventDate: DateTime(2027, 1, 16, 17, 30),
    eventEndDate: DateTime(2027, 1, 16, 19),
    eventVenue: 'Community courtyard, Raghurajpur',
    distanceKm: 8.5,
    description: 'Experience the rhythm and storytelling of Gotipua in Raghurajpur, Odisha. Gather for a community performance celebrating a living dance tradition.',
  ),
  const Listing(
    id: 'heritage-walk',
    additionalImages: [
      'assets/images/village.jpg',
      'assets/images/attraction_massanjore.jpg',
    ],
    hostDescription: 'Guides from the local community sharing the village lanes and terracotta heritage of Maluti. Explore at an easy pace and hear the stories that connect the temples with village life.',
    title: 'Walk the heritage lanes of Maluti',
    type: ListingType.service,
    category: 'Village walks',
    village: malutiVillage,
    image: 'assets/images/nature.jpg',
    price: 450,
    priceUnit: 'person',
    host: 'Maluti Local Guides',
    distanceKm: 1.8,
    description: 'Explore Maluti in Jharkhand with a local guide. Wander through village lanes, discover its terracotta temple heritage and hear the stories behind the details.',
  ),
  const Listing(
    id: 'pattachitra',
    additionalImages: ['assets/images/village.jpg', 'assets/images/music.jpg'],
    hostDescription: 'A village artists collective working with the painted storytelling traditions of Raghurajpur. Discover the patient craftsmanship and cultural stories behind each piece.',
    title: 'Pattachitra stories from Raghurajpur',
    type: ListingType.product,
    category: 'Handicrafts',
    village: raghurajpurVillage,
    image: 'assets/images/craft.jpg',
    price: 650,
    priceUnit: 'piece',
    host: 'Raghurajpur Artists Collective',
    distanceKm: 12.4,
    description: 'Discover the Pattachitra tradition of Odisha in Raghurajpur. Meet village artists, explore intricate painted stories and enquire about a handmade piece for your collection.',
  ),
  Listing(
    id: 'paitkar-workshop',
    additionalImages: const [
      'assets/images/village.jpg',
      'assets/images/nature.jpg',
    ],
    hostDescription: 'Artists from Amadubi sharing Paitkar scroll painting through hands-on introductions. Meet the makers and discover how colour and storytelling connect with local life.',
    title: 'Paint a Paitkar story in Amadubi',
    type: ListingType.event,
    category: 'Art & culture',
    village: amadubiVillage,
    image: 'assets/images/craft.jpg',
    price: 200,
    priceUnit: 'person',
    host: 'Amadubi Artists Collective',
    eventDate: DateTime(2027, 1, 24, 10),
    eventEndDate: DateTime(2027, 1, 24, 12),
    eventVenue: 'Village art space, Amadubi',
    distanceKm: 2.1,
    description: 'Spend a morning exploring Paitkar scroll painting in Amadubi, Jharkhand. Meet local artists and try telling a story through colour and traditional painting techniques.',
  ),
]);

Listing? listingById(String? id, {Iterable<Listing>? source}) {
  for (final listing in source ?? demoListings) {
    if (listing.id == id) return listing;
  }
  return null;
}

List<Listing> filterListings({
  Iterable<Listing>? source,
  String query = '',
  TourismState? state,
  Village? village,
  ListingType? type,
  String? category,
  bool nearestFirst = false,
}) {
  final keywords = query.toLowerCase().trim().split(RegExp(r'\s+'));
  final results = (source ?? demoListings)
      .where((listing) {
        final searchableText =
            '${listing.title} ${listing.village.name} ${listing.state.label} ${listing.category} ${listing.type.label} ${listing.host} ${listing.description}'
                .toLowerCase();
        return (state == null || listing.state.id == state.id) &&
            (village == null || listing.village.id == village.id) &&
            (type == null || listing.type == type) &&
            (category == null || listing.category == category) &&
            keywords.every(searchableText.contains);
      })
      .toList(growable: false);
  if (nearestFirst) {
    results.sort(
      (first, second) => first.distanceKm.compareTo(second.distanceKm),
    );
  }
  return results;
}

List<String> listingCategories({
  Iterable<Listing>? source,
  required TourismState state,
  ListingType? type,
}) {
  return ((source ?? demoListings)
      .where(
        (listing) =>
            listing.state.id == state.id &&
            (type == null || listing.type == type),
      )
      .map((listing) => listing.category)
      .toSet()
      .toList()
    ..sort());
}

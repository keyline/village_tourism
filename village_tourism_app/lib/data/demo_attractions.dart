import '../models/attraction.dart';
import '../models/tourism_state.dart';
import '../models/village.dart';
import 'demo_locations.dart';

const demoAttractions = [
  Attraction(
    id: 'konark-sun-temple',
    name: 'Konark Sun Temple',
    category: 'Heritage',
    place: 'Konark',
    state: odishaState,
    villages: [raghurajpurVillage, pipiliVillage],
    image: 'assets/images/attraction_konark.webp',
    description: 'Discover the stone-carved stories of Konark, on the coast of Odisha. The Sun Temple is shaped like a monumental chariot, with sculpted wheels and intricate details that invite a closer look. Pair a heritage visit with time in the nearby craft villages.',
    highlights: [
      'Temple architecture and sculpted chariot wheels',
      'Intricate stone carvings and heritage views',
      'Craft village discoveries in Raghurajpur and Pipili',
    ],
  ),
  Attraction(
    id: 'dalma-wildlife-sanctuary',
    name: 'Dalma Wildlife Sanctuary',
    category: 'Nature & wildlife',
    place: 'Near Jamshedpur',
    state: jharkhandState,
    villages: [amadubiVillage],
    image: 'assets/images/nature.jpg',
    description: 'Make time for the forested hills of Dalma, near Jamshedpur in Jharkhand. Discover a quieter landscape of woodland and hill views, then connect your visit with the art and village stories of Amadubi.',
    highlights: [
      'Forested hills and natural surroundings',
      'A landscape for nature observation',
      'Paitkar art and village life in Amadubi',
    ],
  ),
  Attraction(
    id: 'puri-beach',
    name: 'Puri Beach',
    category: 'Coastal escape',
    place: 'Puri',
    state: odishaState,
    villages: [raghurajpurVillage, pipiliVillage],
    image: 'assets/images/attraction_puri.webp',
    description: 'Find a slower moment on the coast at Puri, Odisha. Take in the sea views and the rhythm of the shoreline. Combine a coastal escape with the painted stories of Raghurajpur and the colourful applique traditions of Pipili.',
    highlights: [
      'Sea views and coastal scenery',
      'Time to unwind by the shoreline',
      'Local crafts in Raghurajpur and Pipili',
    ],
  ),
  Attraction(
    id: 'massanjore-dam',
    name: 'Massanjore Dam',
    category: 'Lakeside escape',
    place: 'Dumka district',
    state: jharkhandState,
    villages: [malutiVillage],
    image: 'assets/images/attraction_massanjore.jpg',
    description: 'Discover the broad reservoir and hill views of Massanjore Dam in the Dumka district of Jharkhand. Enjoy a change of pace by the water and add a village heritage experience in Maluti to your regional itinerary.',
    highlights: [
      'Reservoir scenery and surrounding hills',
      'Views of the dam and water landscape',
      'Terracotta temple heritage in Maluti',
    ],
  ),
];

Attraction? attractionById(String? id) {
  for (final attraction in demoAttractions) {
    if (attraction.id == id) {
      return attraction;
    }
  }
  return null;
}

List<Attraction> nearbyAttractions({TourismState? state, Village? village}) {
  return demoAttractions
      .where(
        (attraction) =>
            (state == null || attraction.state.id == state.id) &&
            (village == null ||
                attraction.villages.any((nearby) => nearby.id == village.id)),
      )
      .toList(growable: false);
}

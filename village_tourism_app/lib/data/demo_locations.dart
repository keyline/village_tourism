import '../models/tourism_state.dart';
import '../models/village.dart';

const odishaState = TourismState(
  id: 'odisha',
  label: 'Odisha',
  image: 'assets/images/village.jpg',
);
const jharkhandState = TourismState(
  id: 'jharkhand',
  label: 'Jharkhand',
  image: 'assets/images/nature.jpg',
);

const tourismStates = [odishaState, jharkhandState];

const raghurajpurVillage = Village(
  id: 'odisha-raghurajpur',
  name: 'Raghurajpur',
  image: 'assets/images/craft.jpg',
  description:
      'Painted stories, Pattachitra artists and the rhythm of Gotipua dance.',
  state: odishaState,
  district: 'Puri',
);
const pipiliVillage = Village(
  id: 'odisha-pipili',
  name: 'Pipili',
  image: 'assets/images/village.jpg',
  description:
      'Colourful applique traditions and handmade treasures from local makers.',
  state: odishaState,
  district: 'Puri',
);
const amadubiVillage = Village(
  id: 'jharkhand-amadubi',
  name: 'Amadubi',
  image: 'assets/images/stay.jpg',
  description: 'Paitkar scroll painting, welcoming village hosts and a slower pace of life.',
  state: jharkhandState,
  district: 'East Singhbhum',
);
const malutiVillage = Village(
  id: 'jharkhand-maluti',
  name: 'Maluti',
  image: 'assets/images/nature.jpg',
  description: 'Terracotta temple heritage, quiet lanes and stories shared by local guides.',
  state: jharkhandState,
  district: 'East Singhbhum',
);

const tourismVillages = [
  raghurajpurVillage,
  pipiliVillage,
  amadubiVillage,
  malutiVillage,
];

List<Village> villagesForState(String stateId) => tourismVillages
    .where((village) => village.state.id == stateId)
    .toList(growable: false);

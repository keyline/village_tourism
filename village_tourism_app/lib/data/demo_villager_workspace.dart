import '../models/listing.dart';
import '../models/tourist_activity.dart';
import '../models/villager_listing.dart';
import 'demo_listings.dart';
import 'demo_locations.dart';

final demoVillagerListings = List<VillagerListing>.unmodifiable([
  for (final id in ['pattachitra', 'gotipua-evening'])
    VillagerListing(
      ownerPhone: '9000000003',
      listing: listingById(id)!,
      status: ListingApprovalStatus.approved,
      updatedAt: DateTime(2026, 12, 1),
    ),
  VillagerListing(
    ownerPhone: '9000000003',
    listing: const Listing(
      id: 'host-art-session',
      title: 'Learn Pattachitra with a village artist',
      type: ListingType.service,
      category: 'Art & culture',
      village: raghurajpurVillage,
      image: 'assets/images/craft.jpg',
      price: 500,
      priceUnit: 'session',
      host: 'Bina',
      description: 'Meet a local artist and learn the colours and stories behind Pattachitra painting.',
      distanceKm: 0,
    ),
    status: ListingApprovalStatus.pending,
    updatedAt: DateTime(2026, 12, 2),
  ),
  VillagerListing(
    ownerPhone: '9000000003',
    listing: const Listing(
      id: 'host-family-stay',
      title: 'A village stay with our family',
      type: ListingType.accommodation,
      category: 'Homestays',
      village: raghurajpurVillage,
      image: 'assets/images/stay.jpg',
      price: 1200,
      priceUnit: 'night',
      host: 'Bina',
      description: 'Stay with our family in Raghurajpur and discover the village at a slower pace.',
      distanceKm: 0,
    ),
    status: ListingApprovalStatus.rejected,
    updatedAt: DateTime(2026, 12, 2),
    rejectionReason: 'Please describe the room, bathroom facilities and meals included in the price.',
  ),
]);

List<TouristActivity> demoHostRequests() => [
  TouristActivity(
    id: 'HOST-ENQ-1',
    email: 'visitor@example.com',
    name: 'Ananya',
    phone: '',
    listing: listingById('pattachitra')!,
    createdAt: DateTime(2026, 12, 3, 9),
    message:
        'Can I visit your workshop and see a few small paintings this weekend?',
  ),
  TouristActivity(
    id: 'HOST-ENQ-2',
    email: 'mira@example.com',
    name: 'Mira',
    phone: '+91 9123456789',
    listing: listingById('pattachitra')!,
    createdAt: DateTime(2026, 12, 2, 10),
    message: 'Do you have paintings suitable for a gift?',
    hostReply: 'Yes, we have small handmade paintings. You are welcome to visit and choose one.',
    repliedAt: DateTime(2026, 12, 2, 12),
  ),
  TouristActivity(
    id: 'HOST-RSVP-1',
    email: 'arun@example.com',
    name: 'Arun',
    phone: '+91 9876543210',
    listing: listingById('gotipua-evening')!,
    createdAt: DateTime(2026, 12, 3, 8),
  ),
];

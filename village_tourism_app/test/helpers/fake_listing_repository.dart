import 'package:setu/data/demo_villager_accounts.dart';
import 'package:setu/data/demo_villager_workspace.dart';
import 'package:setu/data/listing_editor_options.dart';
import 'package:setu/data/villager_listing_repository.dart';
import 'package:setu/models/listing.dart';
import 'package:setu/models/listing_category.dart';
import 'package:setu/models/villager_listing.dart';
import 'package:setu/providers/villager_onboarding_provider.dart';
import 'package:setu/providers/tourist_activity_provider.dart';
import 'package:setu/providers/villager_workspace_provider.dart';

final fakeListingCategories = [
  for (final entry
      in listingCategoryOptions.values.expand((items) => items).toSet().indexed)
    ListingCategory(
      id: entry.$1 + 1,
      name: entry.$2,
      listingTypes: [
        for (final option in listingCategoryOptions.entries)
          if (option.value.contains(entry.$2)) option.key,
      ],
    ),
];

class FakeListingRepository extends VillagerListingRepository {
  FakeListingRepository({
    Iterable<VillagerListing>? initialListings,
    DateTime Function()? now,
  }) : items = List.of(initialListings ?? demoVillagerListings),
       _now = now ?? DateTime.now;
  final List<VillagerListing> items;
  List<ListingCategory> categories = List.of(fakeListingCategories);
  final DateTime Function() _now;
  Future<List<VillagerListing>> Function(String, String)? loader;
  Future<VillagerListing> Function(Listing)? saver;
  int _nextId = 1;
  int? lastSubmittedVersion;

  @override
  Future<List<ListingCategory>> fetchCategories() async => categories;

  @override
  Future<List<VillagerListing>> fetchListings(
    String token,
    String phone,
  ) async => loader == null
      ? items.where((item) => item.ownerPhone == phone).toList()
      : loader!(token, phone);

  @override
  Future<VillagerListing> save(
    String token,
    String phone,
    Listing listing, {
    String? id,
    required int version,
    bool reactivate = false,
  }) async {
    lastSubmittedVersion = version;
    if (saver != null) return saver!(listing);
    final registration = demoVillagerApplications
        .firstWhere((item) => item.registration.phone == phone)
        .registration;
    final saved = VillagerListing(
      ownerPhone: phone,
      status: ListingApprovalStatus.pending,
      updatedAt: _now(),
      submissionVersion: version + 1,
      listing: Listing(
        id: id ?? 'VILLAGER-${_nextId++}',
        title: listing.title.trim(),
        description: listing.description.trim(),
        type: listing.type,
        category: listing.category,
        categoryId: listing.categoryId,
        village: registration.village,
        host: registration.name,
        distanceKm: 0,
        image: listing.image,
        additionalImages: listing.additionalImages,
        price: listing.price,
        priceUnit: listing.priceUnit,
        eventDate: listing.type == ListingType.event ? listing.eventDate : null,
        eventEndDate: listing.type == ListingType.event
            ? listing.eventEndDate
            : null,
        eventVenue: listing.type == ListingType.event
            ? listing.eventVenue.trim()
            : '',
      ),
    );
    items.removeWhere((item) => item.listing.id == id);
    items.add(saved);
    return saved;
  }

  @override
  Future<VillagerListing> deactivate(
    String token,
    String phone,
    VillagerListing item,
  ) async {
    final saved = VillagerListing(
      ownerPhone: phone,
      listing: item.listing,
      status: ListingApprovalStatus.retired,
      submissionVersion: item.submissionVersion + 1,
      updatedAt: _now(),
    );
    items.removeWhere((old) => old.listing.id == item.listing.id);
    items.add(saved);
    return saved;
  }
}

VillagerWorkspaceProvider testWorkspaceProvider(
  VillagerOnboardingProvider session,
  TouristActivityProvider activities, {
  Iterable<VillagerListing>? initialListings,
  DateTime Function()? now,
}) => VillagerWorkspaceProvider(
  session,
  activities,
  repository: FakeListingRepository(initialListings: initialListings, now: now),
  now: now,
);

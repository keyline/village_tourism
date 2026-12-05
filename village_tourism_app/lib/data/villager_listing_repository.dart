import 'dart:typed_data';

import 'package:dio/dio.dart';

import '../models/listing.dart';
import '../models/listing_category.dart';
import '../models/villager_listing.dart';
import '../models/listing_photo.dart';
import '../service/api_client.dart';
import '../service/app_constants.dart';
import '../service/listing_upload_data.dart';
import '../service/api_endpoints.dart';

class VillagerListingRepository {
  VillagerListingRepository({this._client});
  Dio? _client;
  Dio get _dio => _client ??= createApiClient();
  Options _authorized(String token, {bool upload = false}) => Options(
    headers: {'Authorization': 'Bearer $token'},
    sendTimeout: upload ? AppConstants.uploadTimeout : null,
    receiveTimeout: upload ? AppConstants.uploadTimeout : null,
  );

  Future<Uint8List> fetchPhoto(String token, String reference) async {
    if (!ListingPhoto.isStored(reference)) {
      throw const FormatException('Invalid listing photo reference.');
    }
    final response = await _dio.get<List<int>>(
      ApiEndpoints.villagerPhoto(reference.split('/').last),
      options: _authorized(token)..responseType = ResponseType.bytes,
    );
    return Uint8List.fromList(response.data!);
  }

  Future<List<ListingCategory>> fetchCategories() async {
    final rows = await _fetchPages(ApiEndpoints.categories);
    return rows.map(ListingCategory.fromJson).toList();
  }

  Future<List<VillagerListing>> fetchListings(
    String token,
    String phone,
  ) async {
    final rows = await _fetchPages(ApiEndpoints.villagerListings, token: token);
    return rows
        .map((row) => VillagerListing.fromJson(row, ownerPhone: phone))
        .toList();
  }

  Future<List<Map<String, dynamic>>> _fetchPages(
    String path, {
    String? token,
  }) async {
    final rows = <Map<String, dynamic>>[];
    var page = 1;
    var lastPage = 1;
    do {
      final response = await _dio.get<Map<String, dynamic>>(
        path,
        queryParameters: {'page': page},
        options: token == null ? null : _authorized(token),
      );
      if (response.data
          case {'data': final List data, 'meta': {'last_page': final int total}}
          when total >= page) {
        rows.addAll(data.cast<Map<String, dynamic>>());
        lastPage = total;
      } else {
        throw const FormatException('Invalid listings response.');
      }
      page++;
    } while (page <= lastPage);
    return rows;
  }

  Future<VillagerListing> save(
    String token,
    String phone,
    Listing listing, {
    String? id,
    required int version,
    bool reactivate = false,
  }) async {
    final data = {
      'title': listing.title.trim(),
      'description': listing.description.trim(),
      'type': listing.type.name,
      'category_id': listing.categoryId,
      'price': listing.price,
      'price_unit': listing.priceUnit,
      'photos': listing.photos,
      'submission_version': version,
      if (listing.type == ListingType.event) ...{
        'event_date': listing.eventDate?.toUtc().toIso8601String(),
        'event_end_date': listing.eventEndDate?.toUtc().toIso8601String(),
        'event_venue': listing.eventVenue.trim(),
      },
    };
    final upload = listing.photos.any((photo) => photo.startsWith('data:'));
    final path = reactivate && id != null
        ? ApiEndpoints.villagerReactivateListing(id)
        : id == null
        ? ApiEndpoints.villagerListings
        : ApiEndpoints.villagerListing(id);
    final payload = upload
        ? listingUploadData(data, update: id != null && !reactivate)
        : data;
    final response = await _dio.request<Map<String, dynamic>>(
      path,
      data: payload,
      options: _authorized(token, upload: upload)
        ..method = id != null && !reactivate && !upload ? 'PUT' : 'POST',
    );
    return VillagerListing.fromJson(
      response.data!['data'] as Map<String, dynamic>,
      ownerPhone: phone,
    );
  }

  Future<VillagerListing> deactivate(
    String token,
    String phone,
    VillagerListing item,
  ) async {
    final response = await _dio.post<Map<String, dynamic>>(
      ApiEndpoints.villagerDeactivateListing(item.listing.id),
      data: {'submission_version': item.submissionVersion},
      options: _authorized(token),
    );
    return VillagerListing.fromJson(
      response.data!['data'] as Map<String, dynamic>,
      ownerPhone: phone,
    );
  }

  void close() => _client?.close(force: true);
}

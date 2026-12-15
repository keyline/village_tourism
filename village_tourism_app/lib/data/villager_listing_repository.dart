import 'package:dio/dio.dart';

import '../providers/connection_provider.dart';

import '../models/listing.dart';
import '../models/listing_category.dart';
import '../models/villager_listing.dart';
import '../service/api_client.dart';
import '../service/api_endpoints.dart';

class VillagerListingRepository {
  VillagerListingRepository({this._client, this._connection});
  final ConnectionProvider? _connection;
  Dio? _client;
  Dio get _dio => _client ??= createApiClient(connection: _connection);
  Options _authorized(String token) =>
      Options(headers: {'Authorization': 'Bearer $token'});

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
    final response = reactivate && id != null
        ? await _dio.post<Map<String, dynamic>>(
            ApiEndpoints.villagerReactivateListing(id),
            data: data,
            options: _authorized(token),
          )
        : id == null
        ? await _dio.post<Map<String, dynamic>>(
            ApiEndpoints.villagerListings,
            data: data,
            options: _authorized(token),
          )
        : await _dio.put<Map<String, dynamic>>(
            ApiEndpoints.villagerListing(id),
            data: data,
            options: _authorized(token),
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

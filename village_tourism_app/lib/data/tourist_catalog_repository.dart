import 'package:dio/dio.dart';

import '../providers/connection_provider.dart';

import '../models/app_banner.dart';
import '../models/tourist_listing.dart';
import '../service/api_client.dart';

typedef TouristCatalogPage = ({
  List<TouristListing> items,
  int page,
  int lastPage,
  int total,
});

class TouristCatalogRepository {
  TouristCatalogRepository({this._client, this._connection});
  final ConnectionProvider? _connection;
  Dio? _client;
  Dio get _dio => _client ??= createApiClient(connection: _connection);

  Future<List<AppBanner>> fetchBanners({int? stateId}) async {
    final response = await _dio.get<Map<String, dynamic>>(
      'app-settings/banners',
      queryParameters: {'state_id': ?stateId},
    );
    if (response.data case {'data': final List rows}) {
      return List.unmodifiable(
        rows.map(
          (row) => AppBanner.fromJson(
            row as Map<String, dynamic>,
            Uri.parse(_dio.options.baseUrl),
          ),
        ),
      );
    }
    throw const FormatException('Invalid banners response.');
  }

  Future<TouristCatalogPage> fetchListings({
    Map<String, dynamic> filters = const {},
    int page = 1,
  }) async {
    final response = await _dio.get<Map<String, dynamic>>(
      'tourist/listings',
      queryParameters: {...filters, 'page': page},
    );
    final body = response.data;
    if (body
        case {
          'data': final List rows,
          'meta': {
            'current_page': final int current,
            'last_page': final int last,
            'total': final int total,
          },
        }
        when current == page && last >= current && total >= 0) {
      return (
        items: List<TouristListing>.unmodifiable(
          rows.map(
            (row) => TouristListing.fromJson(
              row as Map<String, dynamic>,
              Uri.parse(_dio.options.baseUrl),
            ),
          ),
        ),
        page: current,
        lastPage: last,
        total: total,
      );
    }
    throw const FormatException('Invalid listings response.');
  }

  Future<TouristListing> fetchListing(String module, int id) async {
    if (!touristListingModules.containsKey(module) || id <= 0) {
      throw const FormatException('Invalid listing.');
    }
    final response = await _dio.get<Map<String, dynamic>>(
      'tourist/listings/$module/$id',
    );
    final listing = TouristListing.fromJson(
      response.data!['data'] as Map<String, dynamic>,
      Uri.parse(_dio.options.baseUrl),
    );
    if (listing.id != id || listing.module != module) {
      throw const FormatException('Invalid listing response.');
    }
    return listing;
  }

  void close() => _client?.close(force: true);
}

import 'package:dio/dio.dart';

import '../providers/connection_provider.dart';

import '../models/tourism_state.dart';
import '../models/tourism_district.dart';
import '../models/village.dart';
import '../service/api_client.dart';
import '../service/api_endpoints.dart';

class LocationRepository {
  LocationRepository({this._client, this._connection});
  final ConnectionProvider? _connection;

  Dio? _client;
  Dio get _dio => _client ??= createApiClient(connection: _connection);
  final _locationRequests =
      <(String, int), Future<Response<Map<String, dynamic>>>>{};

  Future<Response<Map<String, dynamic>>> _fetchLocationPage(
    TourismState state,
    int page,
  ) {
    final key = (state.label, page);
    return _locationRequests[key] ??= _dio
        .get<Map<String, dynamic>>(
          ApiEndpoints.registrationLocations,
          queryParameters: {'state': state.label, 'page': page},
        )
        .whenComplete(() {
          _locationRequests.remove(key);
        });
  }

  Future<List<TourismState>> fetchStates() async {
    final response = await _dio.get<Map<String, dynamic>>(
      ApiEndpoints.registrationLocations,
    );
    final body = response.data?['data'];
    if (body is! Map<String, dynamic> || body['states'] is! List) {
      throw const FormatException('Invalid states response.');
    }
    final data = body['states'] as List;
    return List.unmodifiable(
      data.map((row) => TourismState.fromJson(row as Map<String, dynamic>)),
    );
  }

  Future<List<TourismDistrict>> fetchDistricts(TourismState state) async {
    final response = await _fetchLocationPage(state, 1);
    final data = response.data?['data'];
    if (data is! Map<String, dynamic> || data['districts'] is! List) {
      throw const FormatException('Invalid districts response.');
    }
    return List.unmodifiable(
      (data['districts'] as List).map(
        (row) => TourismDistrict.fromJson(row as Map<String, dynamic>),
      ),
    );
  }

  Future<List<Village>> fetchVillages(TourismState state) async {
    final villages = <String, Village>{};
    var page = 1;
    var lastPage = 1;
    do {
      final response = await _fetchLocationPage(state, page);
      final body = response.data;
      if (body
          case {
            'data': {'villages': final List data},
            'meta': {'last_page': final int totalPages},
          }
          when totalPages >= page) {
        lastPage = totalPages;
        for (final row in data) {
          final village = Village.fromJson(
            row as Map<String, dynamic>,
            state: state,
          );
          if ((village.stateId ?? 0) <= 0 || (village.districtId ?? 0) <= 0) {
            throw const FormatException('Invalid registration location.');
          }
          villages[village.id] = village;
        }
      } else {
        throw const FormatException('Invalid villages response.');
      }
      page++;
    } while (page <= lastPage);
    return List.unmodifiable(villages.values);
  }

  void close() => _client?.close(force: true);
}

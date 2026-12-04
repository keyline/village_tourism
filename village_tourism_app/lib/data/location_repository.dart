import 'package:dio/dio.dart';

import '../models/tourism_state.dart';
import '../models/village.dart';
import '../service/api_client.dart';
import '../service/api_endpoints.dart';

class LocationRepository {
  LocationRepository({this._client});

  Dio? _client;
  Dio get _dio => _client ??= createApiClient();

  Future<List<TourismState>> fetchStates() async {
    final response = await _dio.get<Map<String, dynamic>>(ApiEndpoints.states);
    final data = response.data?['data'];
    if (data is! List) throw const FormatException('Invalid states response.');
    return List.unmodifiable(
      data.map((row) => TourismState.fromJson(row as Map<String, dynamic>)),
    );
  }

  Future<List<Village>> fetchVillages(TourismState state) async {
    final villages = <String, Village>{};
    var page = 1;
    var lastPage = 1;
    do {
      final response = await _dio.get<Map<String, dynamic>>(
        ApiEndpoints.villages,
        queryParameters: {'state': state.label, 'page': page},
      );
      final body = response.data;
      if (body
          case {
            'data': final List data,
            'meta': {'last_page': final int totalPages},
          }
          when totalPages >= page) {
        lastPage = totalPages;
        for (final row in data) {
          final village = Village.fromJson(
            row as Map<String, dynamic>,
            state: state,
          );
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

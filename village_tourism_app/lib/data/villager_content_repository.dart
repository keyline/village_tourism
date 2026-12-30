import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';

import '../providers/connection_provider.dart';

import '../models/listing_photo.dart';
import '../models/listing_coordinates.dart';
import '../models/villager_content.dart';
import '../service/api_client.dart';
import '../service/app_constants.dart';
import '../service/api_endpoints.dart';

class VillagerContentRepository {
  VillagerContentRepository({this._client, this._connection}) {
    _mapClient = _client;
  }
  final ConnectionProvider? _connection;
  Dio? _client;
  Dio? _mapClient;
  Dio get _maps => _mapClient ??= createApiClient();
  Dio get _dio => _client ??= createApiClient(connection: _connection);
  Options _authorized(String token) =>
      Options(headers: {'Authorization': 'Bearer $token'});

  Future<ListingMapCenter> fetchMapCenter(
    String token,
    Map<String, dynamic> area,
  ) async {
    final response = await _maps.get<Map<String, dynamic>>(
      'villager/content-location/center',
      queryParameters: area,
      options: _authorized(token),
    );
    return ListingMapCenter.fromJson(response.data!);
  }

  Future<Uint8List> fetchLocationMap(
    String token,
    ListingCoordinates point,
    int zoom, {
    int height = 240,
  }) async {
    final response = await _maps.get<List<int>>(
      'villager/content-location/map',
      queryParameters: {
        'latitude': point.latitude,
        'longitude': point.longitude,
        'zoom': zoom,
        'width': 360,
        'height': height,
      },
      options: _authorized(token).copyWith(responseType: ResponseType.bytes),
    );
    return Uint8List.fromList(response.data!);
  }

  Future<List<ContentSection>> fetchModules(String token) async {
    final response = await _dio.get<Map<String, dynamic>>(
      ApiEndpoints.villagerContentModules,
      options: _authorized(token),
    );
    return (response.data!['data'] as List)
        .map((item) => ContentSection.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  Future<ContentFormDefinition> fetchOptions(
    String token,
    String module,
  ) async {
    final response = await _dio.get<Map<String, dynamic>>(
      ApiEndpoints.villagerContentOptions(module),
      options: _authorized(token),
    );
    return ContentFormDefinition.fromJson(
      response.data!['data'] as Map<String, dynamic>,
    );
  }

  Future<List<VillagerContentRecord>> fetchRecords(
    String token,
    String module,
  ) async {
    final records = <VillagerContentRecord>[];
    var page = 1;
    var lastPage = 1;
    do {
      final response = await _dio.get<Map<String, dynamic>>(
        ApiEndpoints.villagerContent(module),
        options: _authorized(token),
        queryParameters: {'page': page},
      );
      final body = response.data!;
      records.addAll(
        (body['data'] as List).map(
          (item) =>
              VillagerContentRecord.fromJson(item as Map<String, dynamic>),
        ),
      );
      lastPage = (body['meta'] as Map)['last_page'] as int;
      if (lastPage < page) {
        throw const FormatException('Invalid content pages.');
      }
      page++;
    } while (page <= lastPage);
    return records;
  }

  Future<VillagerContentRecord> fetchRecord(
    String token,
    String module,
    int id,
  ) async {
    final response = await _dio.get<Map<String, dynamic>>(
      ApiEndpoints.villagerContentRecord(module, id),
      options: _authorized(token),
    );
    return VillagerContentRecord.fromJson(
      response.data!['data'] as Map<String, dynamic>,
    );
  }

  Future<VillagerContentRecord> save(
    String token,
    String module,
    Map<String, dynamic> values, {
    int? id,
    int? version,
    bool reactivate = false,
    List<String> photos = const [],
    List<String> photoDescriptions = const [],
    List<int> removedPhotoIds = const [],
    Map<int, String> existingPhotoDescriptions = const {},
  }) async {
    final details = {
      ...values,
      if (id != null) 'version': version,
      if (removedPhotoIds.isNotEmpty) 'remove_photo_ids': removedPhotoIds,
      if (existingPhotoDescriptions.isNotEmpty)
        'existing_photo_descriptions': {
          for (final entry in existingPhotoDescriptions.entries)
            entry.key.toString(): entry.value,
        },
    };
    final data = FormData.fromMap({'details': jsonEncode(details)});
    for (var index = 0; index < photos.length; index++) {
      final bytes = ListingPhoto.bytes(photos[index]);
      if (bytes == null) {
        throw const FormatException(
          'A photo is invalid or exceeds 200 KB. Select it again before uploading.',
        );
      }
      final mime = ListingPhoto.mimeType(bytes)!;
      final extension = mime == 'image/jpeg' ? 'jpg' : mime.split('/').last;
      data.files.add(
        MapEntry(
          'photos[$index][file]',
          MultipartFile.fromBytes(
            bytes,
            filename: 'photo.$extension',
            contentType: DioMediaType.parse(mime),
          ),
        ),
      );
      data.fields.add(
        MapEntry(
          'photos[$index][description]',
          index < photoDescriptions.length ? photoDescriptions[index] : '',
        ),
      );
    }
    final path = id == null
        ? ApiEndpoints.villagerContent(module)
        : '${ApiEndpoints.villagerContentRecord(module, id)}${reactivate ? '/reactivate' : ''}';
    final response = await _dio.post<Map<String, dynamic>>(
      path,
      data: data,
      options: _authorized(token)
          .copyWith(sendTimeout: AppConstants.uploadTimeout),
    );
    return VillagerContentRecord.fromJson(
      response.data!['data'] as Map<String, dynamic>,
    );
  }

  Future<VillagerContentRecord> deactivate(
    String token,
    VillagerContentRecord record,
  ) async {
    final response = await _dio.post<Map<String, dynamic>>(
      '${ApiEndpoints.villagerContentRecord(record.module, record.id)}/deactivate',
      data: {'version': record.version},
      options: _authorized(token),
    );
    return VillagerContentRecord.fromJson(
      response.data!['data'] as Map<String, dynamic>,
    );
  }

  Future<Uint8List> photo(
    String token,
    String module,
    int id,
    int photoId, {
    bool thumbnail = true,
  }) async {
    final response = await _dio.get<List<int>>(
      ApiEndpoints.villagerContentPhoto(module, id, photoId),
      queryParameters: {'thumbnail': thumbnail ? 1 : 0},
      options: Options(
        headers: {'Authorization': 'Bearer $token'},
        responseType: ResponseType.bytes,
      ),
    );
    return Uint8List.fromList(response.data!);
  }

  void close() {
    _client?.close(force: true);
    if (!identical(_client, _mapClient)) _mapClient?.close(force: true);
  }
}

import 'package:dio/dio.dart';

import '../models/listing_photo.dart';

FormData listingUploadData(Map<String, dynamic> data, {required bool update}) {
  final fields = Map<String, dynamic>.of(data);
  final photos = fields.remove('photos') as List<String>;
  if (update) fields['_method'] = 'PUT';
  for (final (index, photo) in photos.indexed) {
    final bytes = ListingPhoto.bytes(photo);
    if (photo.startsWith('data:') && bytes == null) {
      throw const FormatException('Invalid photo upload.');
    }
    final mime = bytes == null ? null : ListingPhoto.mimeType(bytes)!;
    fields['photos[$index]'] = bytes == null
        ? photo
        : MultipartFile.fromBytes(
            bytes,
            filename: 'photo-${index + 1}.${mime!.split('/').last}',
            contentType: DioMediaType.parse(mime),
          );
  }
  return FormData.fromMap(fields);
}

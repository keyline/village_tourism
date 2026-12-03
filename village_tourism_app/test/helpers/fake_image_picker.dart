import 'dart:async';
import 'dart:convert';

import 'package:image_picker/image_picker.dart';

class FakeImagePicker extends ImagePicker {
  List<XFile> files = [];
  Object? error;
  Completer<List<XFile>>? pending;
  int? requestedLimit;
  double? requestedWidth;
  int? requestedQuality;
  ImageSource? requestedSource;

  static XFile image() => XFile.fromData(
    base64Decode(
      'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNk+A8AAQUBAScY42YAAAAASUVORK5CYII=',
    ),
    name: 'photo.png',
    mimeType: 'image/png',
  );

  @override
  bool supportsImageSource(ImageSource source) => true;

  @override
  Future<List<XFile>> pickMultiImage({
    double? maxWidth,
    double? maxHeight,
    int? imageQuality,
    int? limit,
    bool requestFullMetadata = true,
  }) async {
    requestedSource = ImageSource.gallery;
    requestedLimit = limit;
    requestedWidth = maxWidth;
    requestedQuality = imageQuality;
    if (error != null) throw error!;
    return pending?.future ?? Future.value(files);
  }

  @override
  Future<XFile?> pickImage({
    required ImageSource source,
    double? maxWidth,
    double? maxHeight,
    int? imageQuality,
    CameraDevice preferredCameraDevice = CameraDevice.rear,
    bool requestFullMetadata = true,
  }) async {
    requestedSource = source;
    if (error != null) throw error!;
    return files.firstOrNull;
  }

  @override
  Future<LostDataResponse> retrieveLostData() async => files.isEmpty
      ? LostDataResponse.empty()
      : LostDataResponse(files: files, type: RetrieveType.image);
}

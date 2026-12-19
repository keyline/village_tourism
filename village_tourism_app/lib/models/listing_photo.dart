import 'dart:convert';
import 'dart:typed_data';

import '../data/listing_editor_options.dart';

abstract final class ListingPhoto {
  static const maximumInputBytes = 40 * 1024 * 1024;
  static const maximumPixels = 40000000;
  static const maximumBytes = 200 * 1024;

  static String? mimeType(Uint8List bytes) {
    if (bytes.length < 12) return null;
    if (bytes[0] == 0xff && bytes[1] == 0xd8 && bytes[2] == 0xff) {
      return 'image/jpeg';
    }
    if (bytes.take(8).join(',') == '137,80,78,71,13,10,26,10') {
      return 'image/png';
    }
    if (ascii.decode(bytes.sublist(0, 4), allowInvalid: true) == 'RIFF' &&
        ascii.decode(bytes.sublist(8, 12), allowInvalid: true) == 'WEBP') {
      return 'image/webp';
    }
    return null;
  }

  static Uint8List? bytes(String value) {
    if (!value.startsWith('data:image/') ||
        value.length > ((maximumBytes + 2) ~/ 3) * 4 + 64) {
      return null;
    }
    try {
      final data = UriData.parse(value);
      final decoded = data.contentAsBytes();
      return decoded.length <= maximumBytes &&
              mimeType(decoded) == data.mimeType
          ? decoded
          : null;
    } on FormatException {
      return null;
    }
  }

  static bool isValid(String value) =>
      listingSamplePhotos.containsKey(value) || bytes(value) != null;
}

import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter_image_compress/flutter_image_compress.dart';

import '../models/listing_photo.dart';

abstract final class ListingPhotoProcessor {
  static Future<Uint8List> prepare(Uint8List source) async {
    if (source.length > ListingPhoto.maximumInputBytes) {
      throw const FormatException('Each photo must be 40 MB or smaller.');
    }
    if (ListingPhoto.mimeType(source) == null) {
      throw const FormatException('Choose a JPG, PNG or WebP photo.');
    }

    final dimensions = _dimensions(source);
    if (dimensions == null || dimensions.width < 1 || dimensions.height < 1) {
      throw const FormatException('Could not read this photo.');
    }
    _checkPixels(dimensions.width, dimensions.height);
    final buffer = await ui.ImmutableBuffer.fromUint8List(source);
    final codec = await ui.instantiateImageCodecWithSize(
      buffer,
      getTargetSize: (width, height) {
        _checkPixels(width, height);
        final scale = math.min(1600 / math.max(width, height), 1.0);
        return ui.TargetImageSize(
          width: math.max(1, (width * scale).floor()),
          height: math.max(1, (height * scale).floor()),
        );
      },
    );
    try {
      final frame = await codec.getNextFrame();
      try {
        return await _encode(frame.image);
      } finally {
        frame.image.dispose();
      }
    } finally {
      codec.dispose();
    }
  }

  static void _checkPixels(int width, int height) {
    if (width * height > ListingPhoto.maximumPixels) {
      throw const FormatException(
        'Each photo must be 40 megapixels or smaller.',
      );
    }
  }

  // Read only headers so the web codec cannot decode an oversized image first.
  static ({int width, int height})? _dimensions(Uint8List bytes) {
    final data = ByteData.sublistView(bytes);
    switch (ListingPhoto.mimeType(bytes)) {
      case 'image/png':
        if (bytes.length < 33 || data.getUint32(12) != 0x49484452) return null;
        return (width: data.getUint32(16), height: data.getUint32(20));
      case 'image/webp':
        if (bytes.length < 25) return null;
        switch (data.getUint32(12)) {
          case 0x56503858: // VP8X
            if (bytes.length < 30) return null;
            return (
              width: 1 + bytes[24] + (bytes[25] << 8) + (bytes[26] << 16),
              height: 1 + bytes[27] + (bytes[28] << 8) + (bytes[29] << 16),
            );
          case 0x5650384c: // VP8L
            if (bytes[20] != 0x2f) return null;
            final bits = data.getUint32(21, Endian.little);
            return (
              width: (bits & 0x3fff) + 1,
              height: ((bits >> 14) & 0x3fff) + 1,
            );
          case 0x56503820: // VP8
            if (bytes.length < 30) return null;
            return (
              width: data.getUint16(26, Endian.little) & 0x3fff,
              height: data.getUint16(28, Endian.little) & 0x3fff,
            );
        }
      case 'image/jpeg':
        var offset = 2;
        while (offset + 1 < bytes.length) {
          if (bytes[offset++] != 0xff) return null;
          while (offset < bytes.length && bytes[offset] == 0xff) {
            offset++;
          }
          if (offset >= bytes.length) return null;
          final marker = bytes[offset++];
          if (marker == 0xda || marker == 0xd9) return null;
          if (marker == 1 || marker >= 0xd0 && marker <= 0xd7) continue;
          if (offset + 2 > bytes.length) return null;
          final length = data.getUint16(offset);
          if (length < 2 || offset + length > bytes.length) return null;
          if (marker >= 0xc0 &&
              marker <= 0xcf &&
              marker != 0xc4 &&
              marker != 0xc8 &&
              marker != 0xcc) {
            if (length < 8) return null;
            return (
              width: data.getUint16(offset + 5),
              height: data.getUint16(offset + 3),
            );
          }
          offset += length;
        }
    }
    return null;
  }

  static Future<Uint8List> _encode(ui.Image image) async {
    // Flatten transparency onto white before JPEG encoding on every platform.
    final recorder = ui.PictureRecorder();
    ui.Canvas(recorder)
      ..drawColor(const ui.Color(0xFFFFFFFF), ui.BlendMode.src)
      ..drawImage(image, ui.Offset.zero, ui.Paint());
    final picture = recorder.endRecording();
    final ui.Image opaque;
    try {
      opaque = await picture.toImage(image.width, image.height);
    } finally {
      picture.dispose();
    }
    final Uint8List prepared;
    try {
      final data = await opaque.toByteData(format: ui.ImageByteFormat.png);
      if (data == null) {
        throw const FormatException('Could not prepare this photo.');
      }
      prepared = data.buffer.asUint8List(
        data.offsetInBytes,
        data.lengthInBytes,
      );
    } finally {
      opaque.dispose();
    }

    var width = image.width;
    var height = image.height;
    while (true) {
      for (final quality in [90, 80, 70, 60]) {
        final result = await FlutterImageCompress.compressWithList(
          prepared,
          minWidth: width,
          minHeight: height,
          quality: quality,
          format: CompressFormat.jpeg,
          keepExif: false,
        );
        if (ListingPhoto.mimeType(result) != 'image/jpeg') {
          throw const FormatException('Could not prepare this photo.');
        }
        if (result.length <= ListingPhoto.maximumBytes) return result;
      }
      final nextWidth = math.max(1, (width * .8).floor());
      final nextHeight = math.max(1, (height * .8).floor());
      if (nextWidth == width && nextHeight == height) {
        throw const FormatException(
          'Could not reduce this photo to 200 KB. Please choose another image.',
        );
      }
      width = nextWidth;
      height = nextHeight;
    }
  }
}

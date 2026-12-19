import 'dart:async';
import 'dart:math';
import 'dart:typed_data';
import 'dart:ui' as ui;

Future<Uint8List> photoTestPng({
  int width = 80,
  int height = 40,
  bool noisy = false,
  bool transparent = false,
}) async {
  final random = Random(12);
  final pixels = Uint8List(width * height * 4);
  for (var offset = 0; offset < pixels.length; offset += 4) {
    pixels[offset] = noisy ? random.nextInt(256) : 180;
    pixels[offset + 1] = noisy ? random.nextInt(256) : 70;
    pixels[offset + 2] = noisy ? random.nextInt(256) : 30;
    pixels[offset + 3] = transparent ? 0 : 255;
  }
  final completer = Completer<ui.Image>();
  ui.decodeImageFromPixels(
    pixels,
    width,
    height,
    ui.PixelFormat.rgba8888,
    completer.complete,
  );
  final image = await completer.future;
  try {
    final data = (await image.toByteData(format: ui.ImageByteFormat.png))!;
    return data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
  } finally {
    image.dispose();
  }
}

Future<({int width, int height, Uint8List pixels})> readTestPhoto(
  Uint8List bytes,
) async {
  final codec = await ui.instantiateImageCodec(bytes);
  try {
    final frame = await codec.getNextFrame();
    try {
      final data = (await frame.image.toByteData())!;
      return (
        width: frame.image.width,
        height: frame.image.height,
        pixels: data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
      );
    } finally {
      frame.image.dispose();
    }
  } finally {
    codec.dispose();
  }
}

Uint8List pngWithDimensions(Uint8List png, int width, int height) {
  final bytes = Uint8List.fromList(png);
  final data = ByteData.sublistView(bytes);
  data.setUint32(16, width);
  data.setUint32(20, height);
  var crc = 0xffffffff;
  for (final byte in bytes.sublist(12, 29)) {
    crc ^= byte;
    for (var bit = 0; bit < 8; bit++) {
      crc = (crc >> 1) ^ ((crc & 1) == 1 ? 0xedb88320 : 0);
    }
  }
  data.setUint32(29, crc ^ 0xffffffff);
  return bytes;
}

Uint8List jpegWithPortraitOrientation(Uint8List jpeg) => Uint8List.fromList([
  ...jpeg.take(2),
  0xff,
  0xe1,
  0,
  34,
  0x45,
  0x78,
  0x69,
  0x66,
  0,
  0,
  0x49,
  0x49,
  42,
  0,
  8,
  0,
  0,
  0,
  1,
  0,
  0x12,
  1,
  3,
  0,
  1,
  0,
  0,
  0,
  6,
  0,
  0,
  0,
  0,
  0,
  0,
  0,
  ...jpeg.skip(2),
]);

import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:setu/models/listing_photo.dart';
import 'package:setu/service/listing_photo_processor.dart';

import 'helpers/fake_image_compressor.dart';
import 'helpers/fake_image_picker.dart';
import 'helpers/photo_test_images.dart';
import 'helpers/real_image_compressor.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  registerRealImageCompressor();

  group('photo preparation policy', () {
    late FlutterImageCompressPlatform original;
    late FakeImageCompressor compressor;
    setUp(() {
      original = FlutterImageCompressPlatform.instance;
      compressor = FakeImageCompressor();
      FlutterImageCompressPlatform.instance = compressor;
    });
    tearDown(() => FlutterImageCompressPlatform.instance = original);

    test('lossy, lossless and transparent WebP photos are accepted', () async {
      for (final encoded in [
        'UklGRiQAAABXRUJQVlA4IBgAAAAwAQCdASoCAAEAAUAmJaQAA3AA/vz0AAA=',
        'UklGRh4AAABXRUJQVlA4TBEAAAAvAQAAAAdQoyKXov+BiOh/AAA=',
        'UklGRlwAAABXRUJQVlA4WAoAAAAQAAAAAQAAAAAAQUxQSAMAAAAAh/8AVlA4IDIAAADwAQCdASoCAAEAAUAmJaACdLoAAwkG+4AA/vb/03v2/shx/7jsDdeLf/ln/n98XejAAA==',
      ]) {
        await ListingPhotoProcessor.prepare(base64Decode(encoded));
        final prepared = await readTestPhoto(compressor.calls.last.bytes);
        expect((prepared.width, prepared.height), (2, 1));
      }
    });

    test('camera EXIF orientation is baked into the prepared pixels', () async {
      final source = jpegWithPortraitOrientation(FakeImageCompressor.jpeg());
      await ListingPhotoProcessor.prepare(source);
      final prepared = await readTestPhoto(compressor.calls.single.bytes);
      expect((prepared.width, prepared.height), (1, 2));
    });

    test(
      'portrait photos keep proportions and transparent pixels become white',
      () async {
        final source = await photoTestPng(
          width: 1000,
          height: 2000,
          transparent: true,
        );
        final unchanged = Uint8List.fromList(source);
        final result = await ListingPhotoProcessor.prepare(source);
        expect(result.length, lessThanOrEqualTo(ListingPhoto.maximumBytes));
        final prepared = await readTestPhoto(compressor.calls.single.bytes);
        expect((prepared.width, prepared.height), (800, 1600));
        expect(prepared.pixels.take(4), [255, 255, 255, 255]);
        expect(source, unchanged);
      },
    );

    test(
      'quality reduces before dimensions and retries use the prepared source',
      () async {
        final oversized = Uint8List(ListingPhoto.maximumBytes + 1)
          ..setRange(
            0,
            FakeImageCompressor.jpeg().length,
            FakeImageCompressor.jpeg(),
          );
        compressor.encode = (bytes, width, height, quality) async =>
            width < 80 && quality == 80
            ? FakeImageCompressor.jpeg()
            : oversized;
        await ListingPhotoProcessor.prepare(await photoTestPng());
        expect(compressor.calls.map((call) => call.quality), [
          90,
          80,
          70,
          60,
          90,
          80,
        ]);
        expect(compressor.calls.map((call) => (call.width, call.height)), [
          (80, 40),
          (80, 40),
          (80, 40),
          (80, 40),
          (64, 32),
          (64, 32),
        ]);
        expect(
          compressor.calls.every(
            (call) => identical(call.bytes, compressor.calls.first.bytes),
          ),
          isTrue,
        );
      },
    );

    test('large originals are accepted while unsafe sizes and resolutions are rejected', () async {
      final png = await FakeImagePicker.image().readAsBytes();
      final large = Uint8List(6 * 1024 * 1024)..setRange(0, png.length, png);
      expect(
        (await ListingPhotoProcessor.prepare(large)).length,
        lessThanOrEqualTo(ListingPhoto.maximumBytes),
      );
      final calls = compressor.calls.length;
      await expectLater(
        ListingPhotoProcessor.prepare(
          Uint8List(ListingPhoto.maximumInputBytes + 1),
        ),
        throwsA(
          isA<FormatException>().having(
            (error) => error.message,
            'message',
            contains('40 MB'),
          ),
        ),
      );
      await expectLater(
        ListingPhotoProcessor.prepare(pngWithDimensions(png, 8000, 6000)),
        throwsA(
          isA<FormatException>().having(
            (error) => error.message,
            'message',
            contains('40 megapixels'),
          ),
        ),
      );
      expect(compressor.calls, hasLength(calls));
    });

    test('empty output, undecodable files and compression failure never return an upload', () async {
      final source = await FakeImagePicker.image().readAsBytes();
      compressor.encode = (_, _, _, _) async => Uint8List(0);
      await expectLater(
        ListingPhotoProcessor.prepare(source),
        throwsFormatException,
      );
      compressor.encode = (_, _, _, _) async =>
          throw StateError('encoder unavailable');
      await expectLater(
        ListingPhotoProcessor.prepare(source),
        throwsStateError,
      );
      await expectLater(
        ListingPhotoProcessor.prepare(
          Uint8List.fromList(source.take(12).toList()),
        ),
        throwsA(anything),
      );
      final oversized = Uint8List(ListingPhoto.maximumBytes + 1)
        ..setRange(
          0,
          FakeImageCompressor.jpeg().length,
          FakeImageCompressor.jpeg(),
        );
      compressor.encode = (_, _, _, _) async => oversized;
      await expectLater(
        ListingPhotoProcessor.prepare(source),
        throwsFormatException,
      );
    });

    test(
      'upload validation accepts exactly 200 KB and rejects larger payloads',
      () {
        final atLimit = Uint8List(ListingPhoto.maximumBytes)
          ..setRange(
            0,
            FakeImageCompressor.jpeg().length,
            FakeImageCompressor.jpeg(),
          );
        final overLimit = Uint8List(ListingPhoto.maximumBytes + 1)
          ..setRange(0, atLimit.length, atLimit);
        expect(
          ListingPhoto.bytes(
            Uri.dataFromBytes(atLimit, mimeType: 'image/jpeg').toString(),
          ),
          isNotNull,
        );
        expect(
          ListingPhoto.bytes(
            Uri.dataFromBytes(overLimit, mimeType: 'image/jpeg').toString(),
          ),
          isNull,
        );
      },
    );
  });

  test('real browser encoder produces a viewable JPEG below 200 KB from a large detailed photo', () async {
    final source = await photoTestPng(width: 2400, height: 1600, noisy: true);
    expect(source.length, greaterThan(5 * 1024 * 1024));
    final result = await ListingPhotoProcessor.prepare(source);
    expect(result.length, lessThanOrEqualTo(ListingPhoto.maximumBytes));
    expect(ListingPhoto.mimeType(result), 'image/jpeg');
    final photo = await readTestPhoto(result);
    expect(photo.width, lessThanOrEqualTo(1600));
    expect(photo.height, closeTo(photo.width * 2 / 3, 2));
    expect(photo.pixels, isNotEmpty);
  }, skip: !kIsWeb);
}

import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:flutter_image_compress_web/flutter_image_compress_web.dart';

void registerRealImageCompressor() {
  FlutterImageCompressPlatform.instance = FlutterImageCompressWeb();
}

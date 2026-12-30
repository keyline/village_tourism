import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../models/listing_photo.dart';

class AppImage extends StatefulWidget {
  const AppImage({
    required this.asset,
    this.fit = BoxFit.cover,
    this.fallback,
    this.thumbnail = false,
    super.key,
  });

  final String asset;
  final BoxFit fit;
  final Widget? fallback;
  final bool thumbnail;

  @override
  State<AppImage> createState() => _AppImageState();
}

class _AppImageState extends State<AppImage> {
  late Uint8List? _bytes = ListingPhoto.bytes(widget.asset);

  @override
  void didUpdateWidget(AppImage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.asset != widget.asset) {
      _bytes = ListingPhoto.bytes(widget.asset);
    }
  }

  @override
  Widget build(BuildContext context) {
    final ImageProvider image = _bytes != null
        ? MemoryImage(_bytes!)
        : ['http', 'https'].contains(Uri.tryParse(widget.asset)?.scheme)
        ? kIsWeb
              ? NetworkImage(widget.asset)
              : CachedNetworkImageProvider(widget.asset)
        : AssetImage(widget.asset);
    if (!widget.thumbnail) return _image(image);
    final pixelRatio = MediaQuery.devicePixelRatioOf(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        if (!constraints.isTight ||
            constraints.biggest.isEmpty ||
            !constraints.biggest.isFinite ||
            ![BoxFit.cover, BoxFit.contain].contains(widget.fit)) {
          return _image(image);
        }
        return _image(
          _ThumbnailImage(
            image,
            (constraints.maxWidth * pixelRatio).ceil(),
            (constraints.maxHeight * pixelRatio).ceil(),
            widget.fit,
          ),
        );
      },
    );
  }

  Widget _image(ImageProvider image) => Image(
    image: image,
    fit: widget.fit,
    excludeFromSemantics: true,
    errorBuilder: (context, error, stackTrace) =>
        widget.fallback ??
        ColoredBox(
          color: Theme.of(context).colorScheme.primaryContainer,
          child: Center(
            child: Icon(
              Icons.landscape_outlined,
              color: Theme.of(context).colorScheme.primary,
              size: 32,
            ),
          ),
        ),
  );
}

typedef _ThumbnailKey = ({Object source, int width, int height, BoxFit fit});

class _ThumbnailImage extends ImageProvider<_ThumbnailKey> {
  const _ThumbnailImage(this.source, this.width, this.height, this.fit);

  final ImageProvider source;
  final int width;
  final int height;
  final BoxFit fit;

  @override
  Future<_ThumbnailKey> obtainKey(ImageConfiguration configuration) => source
      .obtainKey(configuration)
      .then((key) => (source: key, width: width, height: height, fit: fit));

  @override
  ImageStreamCompleter loadImage(
    _ThumbnailKey key,
    ImageDecoderCallback decode,
  ) => source.loadImage(
    key.source,
    (buffer, {getTargetSize}) => decode(
      buffer,
      getTargetSize: (intrinsicWidth, intrinsicHeight) {
        final widthScale = key.width / intrinsicWidth;
        final heightScale = key.height / intrinsicHeight;
        final scale = math.min(
          1.0,
          key.fit == BoxFit.cover
              ? math.max(widthScale, heightScale)
              : math.min(widthScale, heightScale),
        );
        return ui.TargetImageSize(
          width: (intrinsicWidth * scale).ceil(),
          height: (intrinsicHeight * scale).ceil(),
        );
      },
    ),
  );
}

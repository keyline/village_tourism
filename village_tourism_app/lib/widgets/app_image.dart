import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../models/listing_photo.dart';

class AppImage extends StatefulWidget {
  const AppImage({
    required this.asset,
    this.fit = BoxFit.cover,
    this.fallback,
    super.key,
  });

  final String asset;
  final BoxFit fit;
  final Widget? fallback;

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
    return Image(
      image: _bytes != null
          ? MemoryImage(_bytes!)
          : ['http', 'https'].contains(Uri.tryParse(widget.asset)?.scheme)
          ? kIsWeb
                ? NetworkImage(widget.asset)
                : CachedNetworkImageProvider(widget.asset)
          : AssetImage(widget.asset) as ImageProvider,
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
}

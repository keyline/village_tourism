import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import '../models/listing_photo.dart';
import 'private_listing_photo.dart';

class AppImage extends StatefulWidget {
  const AppImage({required this.asset, this.fit = BoxFit.cover, super.key});

  final String asset;
  final BoxFit fit;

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
    if (ListingPhoto.isStored(widget.asset)) {
      return PrivateListingPhoto(reference: widget.asset, fit: widget.fit);
    }
    return Image(
      image: _bytes == null ? AssetImage(widget.asset) : MemoryImage(_bytes!),
      fit: widget.fit,
      excludeFromSemantics: true,
      errorBuilder: (context, error, stackTrace) => const ColoredBox(
        color: AppColors.sage,
        child: Center(
          child: Icon(
            Icons.landscape_outlined,
            color: AppColors.forest,
            size: 32,
          ),
        ),
      ),
    );
  }
}

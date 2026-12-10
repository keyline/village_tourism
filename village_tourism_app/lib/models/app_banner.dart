import 'package:flutter/foundation.dart';

import 'tourist_listing.dart';

@immutable
class AppBanner {
  const AppBanner({
    required this.id,
    required this.version,
    required this.title,
    required this.buttonText,
    required this.destination,
    required this.imageUrl,
    this.eyebrow = '',
    this.tagline = '',
  });

  factory AppBanner.fromJson(Map<String, dynamic> json, Uri apiBase) {
    if (json
        case {
          'id': final int id,
          'version': final int version,
          'title': final String title,
          'button_text': final String button,
          'destination': final String destination,
          'image_url': final String image,
          'eyebrow': final String eyebrow,
          'tagline': final String tagline,
        }
        when id > 0 &&
            version > 0 &&
            title.trim().isNotEmpty &&
            button.trim().isNotEmpty &&
            (destination == 'villages' ||
                touristListingModules.containsKey(destination))) {
      final uri = apiBase.resolve(image);
      if (image.isEmpty ||
          !['http', 'https'].contains(uri.scheme) ||
          uri.origin != apiBase.origin ||
          uri.userInfo.isNotEmpty) {
        throw const FormatException('Invalid banner image URL.');
      }
      return AppBanner(
        id: id,
        version: version,
        title: title,
        buttonText: button,
        destination: destination,
        imageUrl: uri.toString(),
        eyebrow: eyebrow,
        tagline: tagline,
      );
    }
    throw const FormatException('Invalid app banner.');
  }

  final int id;
  final int version;
  final String title;
  final String buttonText;
  final String destination;
  final String imageUrl;
  final String eyebrow;
  final String tagline;
}

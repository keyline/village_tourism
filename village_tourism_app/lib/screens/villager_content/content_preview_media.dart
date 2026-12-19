import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../models/villager_content.dart';
import '../../models/youtube_video.dart';
import '../../theme/app_theme.dart';
import '../../widgets/listing_photo_placeholder.dart';
import '../listing_details/widgets/listing_photo_gallery.dart';
import 'content_photo_fields.dart';

Future<void> openContentLink(BuildContext context, Uri uri) async {
  if (!['https', 'http', 'mailto', 'tel'].contains(uri.scheme)) return;
  try {
    if (await launchUrl(uri, mode: LaunchMode.externalApplication)) return;
  } catch (_) {
    // Some devices have no application that can open the link.
  }
  if (context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Could not open this link. Please try again.'),
      ),
    );
  }
}

class ContentPreviewGallery extends StatelessWidget {
  const ContentPreviewGallery({required this.record, super.key});
  final VillagerContentRecord record;

  @override
  Widget build(BuildContext context) {
    if (record.photos.isEmpty) {
      return ListingPhotoPlaceholder(module: record.module);
    }
    final descriptions = record.photos
        .where((photo) => photo.description.isNotEmpty)
        .map((photo) => photo.description)
        .join(' \u00b7 ');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ListingPhotoGallery(
          key: const Key('content-preview-gallery'),
          photos: record.photos.map((photo) => '${photo.id}').toList(),
          photoBuilder: (index, thumbnail) => ContentPhotoPreview(
            key: ValueKey((
              record.id,
              record.version,
              record.photos[index].id,
              thumbnail,
            )),
            module: record.module,
            recordId: record.id,
            photoId: record.photos[index].id,
            thumbnail: thumbnail,
          ),
        ),
        if (descriptions.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              descriptions,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
      ],
    );
  }
}

class ContentPreviewVideos extends StatelessWidget {
  const ContentPreviewVideos({required this.urls, super.key});
  final List<String> urls;

  Widget _card(
    BuildContext context,
    String id,
    int index, {
    bool grid = false,
  }) {
    final thumbnail = Stack(
      fit: StackFit.expand,
      children: [
        Image.network(
          YouTubeVideo.thumbnail(id),
          fit: BoxFit.cover,
          errorBuilder: (_, _, _) => ColoredBox(
            color: AppColors.forTheme(context, JharkhandColors.highlight),
          ),
        ),
        Center(
          child: Container(
            width: 36,
            height: 26,
            decoration: BoxDecoration(
              color: const Color(0xFFFF0000),
              borderRadius: BorderRadius.circular(7),
            ),
            child: const Icon(
              Icons.play_arrow_rounded,
              color: Colors.white,
              size: 22,
            ),
          ),
        ),
      ],
    );
    final caption = Padding(
      padding: const EdgeInsets.all(12),
      child: Row(
        children: [
          Expanded(
            child: Text(
              'Watch on YouTube',
              style: Theme.of(context).textTheme.labelLarge,
            ),
          ),
          const SizedBox(width: 6),
          const Icon(Icons.open_in_new_rounded, size: 16),
        ],
      ),
    );
    return Material(
      color: Colors.white,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: AppColors.line),
      ),
      child: InkWell(
        key: ValueKey('preview-video-$index'),
        onTap: () => openContentLink(context, YouTubeVideo.watch(id)),
        child: Semantics(
          label: 'Watch video ${index + 1} on YouTube',
          excludeSemantics: true,
          child: grid
              ? AspectRatio(aspectRatio: 16 / 9, child: thumbnail)
              : Row(
                  children: [
                    SizedBox(width: 104, height: 72, child: thumbnail),
                    Expanded(child: caption),
                  ],
                ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final videos = [
      for (final (index, url) in urls.indexed)
        if (YouTubeVideo.id(url) case final String id) (index, id),
    ];
    if (videos.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: videos.length == 1
          ? _card(context, videos.single.$2, videos.single.$1)
          : LayoutBuilder(
              builder: (context, constraints) => Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  for (final (index, id) in videos)
                    SizedBox(
                      width: (constraints.maxWidth - 10) / 2,
                      child: _card(context, id, index, grid: true),
                    ),
                ],
              ),
            ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../models/villager_content.dart';
import '../../models/youtube_video.dart';
import '../../theme/app_theme.dart';
import '../../theme/listing_icons.dart';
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

class ContentPreviewGallery extends StatefulWidget {
  const ContentPreviewGallery({required this.record, super.key});
  final VillagerContentRecord record;
  @override
  State<ContentPreviewGallery> createState() => _ContentPreviewGalleryState();
}

class _ContentPreviewGalleryState extends State<ContentPreviewGallery> {
  int _page = 0;

  @override
  Widget build(BuildContext context) {
    final record = widget.record;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: AspectRatio(
            aspectRatio: 1.65,
            child: ColoredBox(
              color: AppColors.sage,
              child: record.photos.isEmpty
                  ? Icon(
                      listingModuleIcon(record.module),
                      color: AppColors.forest,
                      size: 48,
                    )
                  : Stack(
                      children: [
                        PageView.builder(
                          key: const Key('content-preview-gallery'),
                          itemCount: record.photos.length,
                          onPageChanged: (value) =>
                              setState(() => _page = value),
                          itemBuilder: (context, index) => Semantics(
                            image: true,
                            label: record.photos[index].description.isEmpty
                                ? 'Listing photo ${index + 1}'
                                : record.photos[index].description,
                            child: ContentPhotoPreview(
                              key: ValueKey(
                                '${record.id}-${record.version}-${record.photos[index].id}',
                              ),
                              module: record.module,
                              recordId: record.id,
                              photoId: record.photos[index].id,
                              thumbnail: false,
                            ),
                          ),
                        ),
                        if (record.photos.length > 1)
                          Positioned(
                            right: 10,
                            bottom: 10,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 9,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.ink.withValues(alpha: .8),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                '${_page + 1} / ${record.photos.length}',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 11,
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
            ),
          ),
        ),
        if (record.photos.isNotEmpty &&
            record.photos[_page].description.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 7),
            child: Text(
              record.photos[_page].description,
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
          errorBuilder: (_, _, _) => const ColoredBox(color: AppColors.sage),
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

import 'package:flutter/material.dart';

import '../../../theme/app_theme.dart';
import '../../../widgets/app_image.dart';
import '../../../widgets/listing_photo_placeholder.dart';

class ListingPhotoGallery extends StatefulWidget {
  const ListingPhotoGallery({
    required this.photos,
    this.module,
    this.photoBuilder,
    super.key,
  });

  final List<String> photos;
  final String? module;
  final Widget Function(int index, bool thumbnail)? photoBuilder;

  @override
  State<ListingPhotoGallery> createState() => _ListingPhotoGalleryState();
}

class _ListingPhotoGalleryState extends State<ListingPhotoGallery> {
  final _controller = PageController();
  int _currentPhoto = 0;

  Widget _photo(int index, bool thumbnail) =>
      widget.photoBuilder?.call(index, thumbnail) ??
      AppImage(
        asset: widget.photos[index],
        thumbnail: thumbnail,
        fallback: widget.module == null
            ? null
            : ListingPhotoFallback(
                module: widget.module!,
                iconSize: thumbnail ? 28 : 58,
              ),
      );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: AspectRatio(
            aspectRatio: 1.65,
            child: Stack(
              children: [
                PageView.builder(
                  controller: _controller,
                  itemCount: widget.photos.length,
                  onPageChanged: (index) =>
                      setState(() => _currentPhoto = index),
                  itemBuilder: (context, index) => Semantics(
                    image: true,
                    label: 'Listing photo ${index + 1}',
                    child: _photo(index, false),
                  ),
                ),
                if (widget.photos.length > 1)
                  Positioned(
                    right: 10,
                    bottom: 10,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: AppColors.forTheme(
                          context,
                          AppColors.ink,
                        ).withValues(alpha: 0.8),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        child: Text(
                          '${_currentPhoto + 1} / ${widget.photos.length}',
                          style: Theme.of(context).textTheme.labelSmall
                              ?.copyWith(color: Colors.white),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
        if (widget.photos.length > 1) ...[
          const SizedBox(height: 8),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              spacing: 8,
              children: [
                for (var index = 0; index < widget.photos.length; index++)
                  Semantics(
                    button: true,
                    selected: _currentPhoto == index,
                    child: Tooltip(
                      message: 'Show photo ${index + 1}',
                      child: Material(
                        clipBehavior: Clip.antiAlias,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                          side: BorderSide(
                            color: _currentPhoto == index
                                ? Theme.of(context).colorScheme.primary
                                : AppColors.forTheme(context, AppColors.line),
                            width: _currentPhoto == index ? 2 : 1,
                          ),
                        ),
                        child: InkWell(
                          onTap: () => _controller.animateToPage(
                            index,
                            duration: const Duration(milliseconds: 220),
                            curve: Curves.easeOut,
                          ),
                          child: Padding(
                            padding: const EdgeInsets.all(2),
                            child: SizedBox(
                              width: 52,
                              height: 48,
                              child: _photo(index, true),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/villager_content_provider.dart';
import '../../widgets/listing_photo_placeholder.dart';
import '../villager_listing_editor/widgets/listing_photo_picker.dart';
import 'content_editor_values.dart';

class ContentPhotoFields extends StatelessWidget {
  const ContentPhotoFields({
    required this.values,
    required this.onChanged,
    required this.onBusyChanged,
    super.key,
  });
  final ContentEditorValues values;
  final VoidCallback onChanged;
  final ValueChanged<bool> onBusyChanged;

  Widget _description(TextEditingController controller, String label) =>
      TextFormField(
        controller: controller,
        maxLength: 200,
        decoration: InputDecoration(labelText: label, errorMaxLines: 2),
        validator: (value) =>
            (value?.length ?? 0) > 200 ? 'Use at most 200 characters.' : null,
        onChanged: (_) => onChanged(),
      );

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      if (values.existingPhotos.isNotEmpty)
        Text(
          'Photos (optional) · ${values.existingPhotos.length + values.photos.length}/10',
          style: Theme.of(context).textTheme.titleSmall,
        ),
      const SizedBox(height: 8),
      for (final photo in values.existingPhotos)
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Row(
            children: [
              SizedBox(
                width: 76,
                height: 76,
                child: ContentPhotoPreview(
                  key: ValueKey(
                    '${values.original!.module}-${values.original!.id}-${photo.id}',
                  ),
                  module: values.original!.module,
                  recordId: values.original!.id,
                  photoId: photo.id,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _description(
                  values.existingDescriptions[photo.id]!,
                  'Description (optional)',
                ),
              ),
              IconButton(
                tooltip: 'Remove saved photo',
                onPressed: () {
                  values.removedPhotoIds.add(photo.id);
                  onChanged();
                },
                icon: const Icon(Icons.close_rounded, size: 18),
              ),
            ],
          ),
        ),
      if (values.existingPhotos.length < 10)
        ListingPhotoPicker(
          label: values.existingPhotos.isEmpty ? 'Photos' : 'New photos',
          photos: values.photos,
          maximumPhotos: 10 - values.existingPhotos.length,
          photoRequired: false,
          uploadsEnabled: true,
          onChanged: (photos) {
            values.selectPhotos(photos);
            onChanged();
          },
          onBusyChanged: onBusyChanged,
        ),
      for (var index = 0; index < values.photos.length; index++)
        Padding(
          padding: const EdgeInsets.only(top: 12),
          child: _description(
            values.newDescriptions[values.photos[index]]!,
            'New photo ${index + 1} description (optional)',
          ),
        ),
    ],
  );
}

class ContentPhotoPreview extends StatefulWidget {
  const ContentPhotoPreview({
    required this.module,
    required this.recordId,
    required this.photoId,
    this.thumbnail = true,
    super.key,
  });
  final String module;
  final int recordId;
  final int photoId;
  final bool thumbnail;
  @override
  State<ContentPhotoPreview> createState() => _ContentPhotoPreviewState();
}

class _ContentPhotoPreviewState extends State<ContentPhotoPreview> {
  late final Future<Uint8List> _bytes = context
      .read<VillagerContentProvider>()
      .photo(
        widget.module,
        widget.recordId,
        widget.photoId,
        thumbnail: widget.thumbnail,
      );
  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(10),
    child: FutureBuilder<Uint8List>(
      future: _bytes,
      builder: (context, snapshot) => snapshot.hasData
          ? Image.memory(
              snapshot.data!,
              cacheWidth: widget.thumbnail ? null : 1080,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => ListingPhotoFallback(
                module: widget.module,
                iconSize: widget.thumbnail ? 28 : 58,
              ),
            )
          : snapshot.hasError
          ? ListingPhotoFallback(
              module: widget.module,
              iconSize: widget.thumbnail ? 28 : 58,
            )
          : const Center(child: Icon(Icons.photo_outlined)),
    ),
  );
}

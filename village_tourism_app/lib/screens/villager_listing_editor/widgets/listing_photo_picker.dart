import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../../../providers/listing_photo_provider.dart';
import 'listing_photo_previews.dart';
import 'listing_sample_photos.dart';

class ListingPhotoPicker extends StatefulWidget {
  const ListingPhotoPicker({
    required this.photos,
    required this.onChanged,
    required this.onBusyChanged,
    this.samplesOnly = false,
    this.maximumPhotos = 4,
    this.photoRequired = true,
    this.uploadsEnabled = false,
    this.label = 'Photos',
    super.key,
  });
  final String label;
  final bool samplesOnly;
  final int maximumPhotos;
  final bool photoRequired;
  final bool uploadsEnabled;
  final List<String> photos;
  final ValueChanged<List<String>> onChanged;
  final ValueChanged<bool> onBusyChanged;

  @override
  State<ListingPhotoPicker> createState() => _ListingPhotoPickerState();
}

class _ListingPhotoPickerState extends State<ListingPhotoPicker> {
  bool _busy = false;
  String? _error;

  Future<void> _pick(
    ImageSource source,
    FormFieldState<List<String>> field,
  ) async {
    FocusManager.instance.primaryFocus?.unfocus();
    widget.onBusyChanged(true);
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final added = await context.read<ListingPhotoProvider>().pick(
        source,
        widget.maximumPhotos - widget.photos.length,
      );
      if (!mounted || added.isEmpty) return;
      _change(
        {...widget.photos, ...added}.take(widget.maximumPhotos).toList(),
        field,
      );
    } on PhotoSelectionException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } finally {
      if (mounted) {
        setState(() => _busy = false);
        widget.onBusyChanged(false);
      }
    }
  }

  void _change(List<String> photos, FormFieldState<List<String>> field) {
    field.didChange(photos);
    widget.onChanged(photos);
  }

  @override
  Widget build(BuildContext context) {
    final picker = context.watch<ListingPhotoProvider>();
    final text = Theme.of(context).textTheme;
    return FormField<List<String>>(
      initialValue: widget.photos,
      validator: (_) => widget.photoRequired && widget.photos.isEmpty
          ? 'Select at least one photo.'
          : null,
      builder: (field) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            widget.photoRequired
                ? '${widget.label} (${widget.photos.length}/${widget.maximumPhotos})'
                : '${widget.label} (optional) · ${widget.photos.length}/${widget.maximumPhotos}',
            style: text.titleSmall,
          ),
          const SizedBox(height: 3),
          Text(
            widget.samplesOnly
                ? 'First photo is the cover.'
                : 'First photo is the cover. JPG, PNG or WebP, up to 40 MB and '
                      '40 megapixels each. Photos are reduced to 200 KB or less '
                      'before upload.',
            style: text.bodySmall,
          ),
          if (widget.photos.isNotEmpty) ...[
            const SizedBox(height: 8),
            ListingPhotoPreviews(
              photos: widget.photos,
              enabled: !_busy,
              onChanged: (photos) => _change(photos, field),
            ),
          ],
          const SizedBox(height: 8),
          if (!widget.samplesOnly)
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                OutlinedButton.icon(
                  onPressed:
                      _busy || widget.photos.length >= widget.maximumPhotos
                      ? null
                      : () => _pick(ImageSource.gallery, field),
                  icon: const Icon(
                    Icons.add_photo_alternate_outlined,
                    size: 18,
                  ),
                  label: const Text('Gallery'),
                ),
                if (picker.supportsCamera)
                  OutlinedButton.icon(
                    onPressed:
                        _busy || widget.photos.length >= widget.maximumPhotos
                        ? null
                        : () => _pick(ImageSource.camera, field),
                    icon: const Icon(Icons.camera_alt_outlined, size: 18),
                    label: const Text('Camera'),
                  ),
              ],
            ),
          if (_busy)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 8),
              child: Row(
                children: [
                  SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                  SizedBox(width: 8),
                  Expanded(child: Text('Preparing photos...')),
                ],
              ),
            ),
          if (!widget.samplesOnly && picker.hasRecovered)
            TextButton.icon(
              onPressed: _busy
                  ? null
                  : () {
                      final error = picker.recoveryError;
                      final recovered = picker.takeRecovered();
                      _change(
                        {
                          ...widget.photos,
                          ...recovered,
                        }.take(widget.maximumPhotos).toList(),
                        field,
                      );
                      setState(() => _error = error);
                    },
              icon: const Icon(Icons.restore, size: 18),
              label: const Text('Restore interrupted photo selection'),
            ),
          if (_error ?? field.errorText case final error?)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(
                error,
                style: text.bodySmall?.copyWith(
                  color: Theme.of(context).colorScheme.error,
                ),
              ),
            ),
          if (!_busy && !widget.uploadsEnabled)
            ListingSamplePhotos(
              photos: widget.photos,
              onChanged: (photos) => _change(photos, field),
            ),
          Text(
            widget.samplesOnly
                ? 'Photo uploads are not available yet.'
                : widget.uploadsEnabled
                ? 'Photos are uploaded when you submit for review.'
                : 'Photos stay in this demo session. Nothing is uploaded yet.',
            style: text.bodySmall,
          ),
        ],
      ),
    );
  }
}

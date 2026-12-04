import 'package:flutter/material.dart';

import '../../../data/listing_editor_options.dart';
import '../../../widgets/app_image.dart';

class ListingSamplePhotos extends StatelessWidget {
  const ListingSamplePhotos({
    required this.photos,
    required this.onChanged,
    super.key,
  });
  final List<String> photos;
  final ValueChanged<List<String>> onChanged;

  @override
  Widget build(BuildContext context) => ExpansionTile(
    title: Text(
      'Use sample photos',
      style: Theme.of(context).textTheme.bodyMedium,
    ),
    subtitle: Text(
      'For trying the demo only',
      style: Theme.of(context).textTheme.bodySmall,
    ),
    tilePadding: EdgeInsets.zero,
    dense: true,
    visualDensity: VisualDensity.compact,
    shape: const Border(),
    collapsedShape: const Border(),
    expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
    childrenPadding: const EdgeInsets.only(bottom: 8),
    children: [
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final entry in listingSamplePhotos.entries)
            Semantics(
              button: true,
              selected: photos.contains(entry.key),
              label: '${entry.value} photo',
              child: Tooltip(
                message: entry.value,
                child: InkWell(
                  key: ValueKey('photo-${entry.value}'),
                  onTap: () {
                    final updated = List.of(photos);
                    if (updated.contains(entry.key)) {
                      updated.remove(entry.key);
                    } else if (updated.length < 4) {
                      updated.add(entry.key);
                    } else {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Select up to 4 photos.')),
                      );
                      return;
                    }
                    onChanged(updated);
                  },
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: SizedBox(
                      width: 72,
                      height: 64,
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          AppImage(asset: entry.key),
                          if (photos.contains(entry.key))
                            const Align(
                              alignment: Alignment.topRight,
                              child: Icon(
                                Icons.check_circle,
                                color: Colors.white,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    ],
  );
}

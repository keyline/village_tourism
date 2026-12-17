import 'package:flutter/material.dart';

import '../../../widgets/app_image.dart';
import '../../../theme/app_theme.dart';

class ListingPhotoPreviews extends StatelessWidget {
  const ListingPhotoPreviews({
    required this.photos,
    required this.onChanged,
    required this.enabled,
    super.key,
  });
  final List<String> photos;
  final ValueChanged<List<String>> onChanged;
  final bool enabled;

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 8,
    runSpacing: 8,
    children: [
      for (var index = 0; index < photos.length; index++)
        SizedBox(
          width: 132,
          child: Column(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: SizedBox(
                  height: 96,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      AppImage(asset: photos[index]),
                      Positioned(
                        right: 0,
                        top: 0,
                        child: Material(
                          color: Colors.transparent,
                          child: IconButton(
                            tooltip: 'Remove photo ${index + 1}',
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints.tightFor(
                              width: 48,
                              height: 48,
                            ),
                            onPressed: !enabled
                                ? null
                                : () => onChanged(
                                    List.of(photos)..removeAt(index),
                                  ),
                            icon: Container(
                              width: 26,
                              height: 26,
                              decoration: const BoxDecoration(
                                color: Colors.white,
                                shape: BoxShape.circle,
                                boxShadow: [
                                  BoxShadow(
                                    color: Color(0x26000000),
                                    blurRadius: 4,
                                    offset: Offset(0, 1),
                                  ),
                                ],
                              ),
                              child: Icon(
                                Icons.close_rounded,
                                size: 15,
                                color: enabled
                                    ? AppColors.forTheme(context, AppColors.ink)
                                    : AppColors.forTheme(
                                        context,
                                        AppColors.muted,
                                      ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 48),
                child: index == 0
                    ? Center(
                        child: Text(
                          'Cover photo',
                          style: TextStyle(
                            fontSize: 11,
                            color: Theme.of(context).colorScheme.primary,
                          ),
                        ),
                      )
                    : TextButton(
                        onPressed: !enabled
                            ? null
                            : () {
                                final updated = List.of(photos);
                                updated.insert(0, updated.removeAt(index));
                                onChanged(updated);
                              },
                        child: Text('Set cover ${index + 1}'),
                      ),
              ),
            ],
          ),
        ),
    ],
  );
}

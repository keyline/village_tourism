import 'package:flutter/material.dart';

import '../../../widgets/artwork_image.dart';

import '../../../theme/app_theme.dart';

class JharkhandEmptyCard extends StatelessWidget {
  const JharkhandEmptyCard({
    required this.imageAsset,
    required this.message,
    this.description,
    this.action,
    super.key,
  });

  final String imageAsset;
  final String message;
  final String? description;
  final Widget? action;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final scale = (constraints.maxWidth / 391).clamp(.65, 1.6);
      final style = Theme.of(context).textTheme.titleMedium?.copyWith(
        fontSize: 14 * scale,
        height: 1.25,
        fontWeight: FontWeight.w500,
        color: const Color(0xFF2F2F2F),
      );
      return Container(
        padding: EdgeInsets.all(3 * scale),
        decoration: BoxDecoration(
          color: Colors.white,
          border: Border.all(color: JharkhandColors.gold, width: scale),
          borderRadius: BorderRadius.circular(8 * scale),
        ),
        child: Row(
          children: [
            Container(
              width: 75 * scale,
              height: 75 * scale,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: const Color(0xFFEBDEC7),
                borderRadius: BorderRadius.circular(8 * scale),
              ),
              child: ArtworkImage(
                imageAsset,
                width: 42 * scale,
                height: 44 * scale,
                excludeFromSemantics: true,
              ),
            ),
            SizedBox(width: 17 * scale),
            Expanded(
              child: Padding(
                padding: EdgeInsets.only(right: 12 * scale),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(message, style: style),
                    if (description != null) ...[
                      const SizedBox(height: 4),
                      Text(
                        description!,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                    ?action,
                  ],
                ),
              ),
            ),
          ],
        ),
      );
    },
  );
}

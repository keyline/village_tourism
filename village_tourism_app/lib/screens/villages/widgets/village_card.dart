import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../providers/villager_workspace_provider.dart';

import '../../../data/demo_listings.dart';
import '../../../models/village.dart';
import '../../../theme/app_theme.dart';
import '../../../widgets/app_image.dart';

class VillageCard extends StatelessWidget {
  const VillageCard({
    required this.village,
    required this.selected,
    required this.onTap,
    super.key,
  });

  final Village village;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final count = filterListings(
      state: village.state,
      village: village,
      source: context.watch<VillagerWorkspaceProvider>().publicListings,
    ).length;
    return Semantics(
      selected: selected,
      button: true,
      child: Material(
        color: Colors.white,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(
            color: selected
                ? AppColors.forTheme(context, JharkhandColors.primary)
                : AppColors.forTheme(context, AppColors.line),
          ),
        ),
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(10),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: SizedBox(
                    width: 72,
                    height: 82,
                    child: AppImage(asset: village.image, thumbnail: true),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(village.name, style: text.titleSmall),
                      const SizedBox(height: 4),
                      Text(
                        village.description,
                        style: text.bodySmall,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '$count ${count == 1 ? 'experience' : 'experiences'} to explore',
                        style: text.labelSmall?.copyWith(
                          color: AppColors.forTheme(
                            context,
                            JharkhandColors.primary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 4),
                Icon(
                  selected
                      ? Icons.check_circle_outline_rounded
                      : Icons.chevron_right_rounded,
                  size: 18,
                  color: AppColors.forTheme(context, JharkhandColors.primary),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

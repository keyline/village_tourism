import 'package:flutter/material.dart';

import '../../../app_branding.dart';
import '../../../theme/app_theme.dart';
import '../../../theme/heritage_theme.dart';
import '../../../widgets/notifications_button.dart';

class FixedBrandHeader extends StatelessWidget {
  const FixedBrandHeader({super.key});

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.only(
      bottom: HeritageIdentity.of(context) == HeritageRegion.jharkhand ? 0 : 6,
    ),
    child: Material(
      color: Theme.of(context).scaffoldBackgroundColor,
      surfaceTintColor: Colors.transparent,
      elevation: 3,
      shadowColor: AppColors.forTheme(
        context,
        AppColors.brown,
      ).withValues(alpha: .25),
      child: HeritagePaper(
        backgroundColor:
            HeritageIdentity.of(context) == HeritageRegion.jharkhand
            ? Colors.white
            : null,
        showPattern: HeritageIdentity.of(context) != HeritageRegion.jharkhand,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Align(
              alignment: Alignment.topCenter,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1040),
                child: const Padding(
                  padding: EdgeInsets.fromLTRB(16, 12, 16, 2),
                  child: ExploreBrandHeader(),
                ),
              ),
            ),
            if (HeritageIdentity.of(context) == HeritageRegion.jharkhand)
              const HeritageHeaderBorder(),
          ],
        ),
      ),
    ),
  );
}

class ExploreBrandHeader extends StatelessWidget {
  const ExploreBrandHeader({super.key});

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final region = HeritageIdentity.of(context);
    return Stack(
      clipBehavior: Clip.none,
      children: [
        if (region != HeritageRegion.neutral)
          Positioned(
            right: 42,
            top: region == HeritageRegion.odisha ? null : -6,
            bottom: region == HeritageRegion.odisha ? 0 : null,
            width: region == HeritageRegion.odisha ? 112 : 82,
            height: region == HeritageRegion.odisha
                ? 112
                : AppTheme.jharkhandHeaderArtworkHeight,
            child: const HeritageHeaderArtwork(),
          ),
        ConstrainedBox(
          constraints: BoxConstraints(
            minHeight: region == HeritageRegion.jharkhand
                ? AppTheme.jharkhandHeaderHeight - 14
                : 0,
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Container(
                height: 46,
                width: 46,
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.primary,
                  borderRadius: BorderRadius.circular(13),
                ),
                child: const Icon(
                  Icons.spa_outlined,
                  color: Colors.white,
                  size: 23,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          AppBranding.name,
                          style: text.titleLarge?.copyWith(
                            fontSize: 25,
                            letterSpacing: 1,
                            color: region == HeritageRegion.jharkhand
                                ? region.primaryColor
                                : null,
                          ),
                        ),
                        if (region.label case final String label) ...[
                          const SizedBox(width: 9),
                          Flexible(
                            child: Text(
                              label,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: text.labelMedium?.copyWith(
                                color: AppColors.forTheme(
                                  context,
                                  AppColors.terracotta,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      'Discover local experiences',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: text.bodySmall?.copyWith(
                        fontSize: region == HeritageRegion.jharkhand
                            ? 10
                            : null,
                      ),
                    ),
                  ],
                ),
              ),
              const NotificationsButton(),
            ],
          ),
        ),
      ],
    );
  }
}

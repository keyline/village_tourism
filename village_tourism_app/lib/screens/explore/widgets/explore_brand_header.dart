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
      bottom: HeritageIdentity.of(context).usesXdDesign ? 0 : 6,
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
        backgroundColor: HeritageIdentity.of(context).usesXdDesign
            ? Colors.white
            : null,
        showPattern: !HeritageIdentity.of(context).usesXdDesign,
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
            if (HeritageIdentity.of(context).usesXdDesign)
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
    final isOdisha = region == HeritageRegion.odisha;
    return LayoutBuilder(
      builder: (context, constraints) {
        double artworkWidth = 82;
        if (isOdisha) {
          final brandText = TextPainter(
            text: TextSpan(
              text: 'Discover local experiences',
              style: text.bodySmall?.copyWith(fontSize: 10),
            ),
            textDirection: Directionality.of(context),
            textScaler: MediaQuery.textScalerOf(context),
          )..layout();
          // Keep the XD artwork beside the brand, even on compact screens.
          artworkWidth = (constraints.maxWidth - 56 - brandText.width - 8 - 42)
              .clamp(0.0, AppTheme.odishaHeaderArtworkWidth);
          brandText.dispose();
        }
        return Stack(
          clipBehavior: Clip.none,
          children: [
            if (region != HeritageRegion.neutral)
              Positioned(
                right: 42,
                top: isOdisha ? null : -6,
                bottom: isOdisha ? -2 : null,
                width: artworkWidth,
                height: isOdisha
                    ? artworkWidth *
                          AppTheme.odishaHeaderArtworkHeight /
                          AppTheme.odishaHeaderArtworkWidth
                    : AppTheme.jharkhandHeaderArtworkHeight,
                child: const HeritageHeaderArtwork(),
              ),
            ConstrainedBox(
              constraints: BoxConstraints(
                minHeight: region.usesXdDesign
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
                                color: region.usesXdDesign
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
                            fontSize: region.usesXdDesign ? 10 : null,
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
      },
    );
  }
}

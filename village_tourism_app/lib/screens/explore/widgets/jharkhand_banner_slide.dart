import 'package:flutter/material.dart';

import '../../../widgets/artwork_image.dart';

import '../../../models/app_banner.dart';
import '../../../theme/app_theme.dart';
import '../../../widgets/app_image.dart';

class JharkhandBannerSlide extends StatelessWidget {
  const JharkhandBannerSlide({
    required this.banner,
    required this.scale,
    required this.onTap,
    super.key,
  });

  final AppBanner banner;
  final double scale;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    label: banner.tagline.isEmpty ? null : banner.tagline,
    child: Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Stack(
          children: [
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              height: 243 * scale,
              child: Stack(
                key: const Key('jharkhand-banner-photo'),
                fit: StackFit.expand,
                children: [
                  AppImage(asset: banner.imageUrl, thumbnail: true),
                  const ColoredBox(color: Color(0x59000000)),
                ],
              ),
            ),
            Positioned(
              top: 40 * scale,
              left: 32 * scale,
              right: 64 * scale,
              child: Text(
                banner.eyebrow.toUpperCase(),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontFamily: AppTheme.fontFamily,
                  fontSize: 13 * scale,
                  fontWeight: FontWeight.w700,
                  color: JharkhandColors.gold,
                  height: 16 / 13,
                ),
              ),
            ),
            Positioned(
              top: 60 * scale,
              left: 32 * scale,
              right: 32 * scale,
              child: Text(
                banner.title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontFamily: AppTheme.jharkhandFontFamily,
                  fontSize: 28 * scale,
                  fontWeight: FontWeight.w500,
                  height: 29 / 28,
                  color: Colors.white,
                  letterSpacing: 0,
                ),
              ),
            ),
            Positioned(
              top: 141 * scale,
              left: 32 * scale,
              width: 193 * scale,
              height: 42 * scale,
              child: Container(
                padding: EdgeInsets.symmetric(horizontal: 15 * scale),
                decoration: BoxDecoration(
                  color: JharkhandColors.background,
                  border: Border.all(color: JharkhandColors.gold),
                  borderRadius: BorderRadius.circular(21 * scale),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        banner.buttonText,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: AppTheme.jharkhandFontFamily,
                          fontSize: 12 * scale,
                          fontWeight: FontWeight.w500,
                          color: JharkhandColors.primary,
                          letterSpacing: 0,
                        ),
                      ),
                    ),
                    SizedBox(width: 6 * scale),
                    Icon(
                      Icons.arrow_forward_rounded,
                      size: 18 * scale,
                      color: JharkhandColors.primary,
                    ),
                  ],
                ),
              ),
            ),
            Positioned(
              top: 246.55 * scale,
              left: 0,
              right: 0,
              height: 5.1 * scale,
              child: ArtworkImage(
                'assets/images/xd-jharkhand-banner-bottom.svg',
                fit: BoxFit.fill,
                excludeFromSemantics: true,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

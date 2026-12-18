import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

class ArtworkImage extends StatelessWidget {
  const ArtworkImage(
    this.asset, {
    this.width,
    this.height,
    this.fit = BoxFit.contain,
    this.color,
    this.excludeFromSemantics = true,
    super.key,
  });

  final String asset;
  final double? width;
  final double? height;
  final BoxFit fit;
  final Color? color;
  final bool excludeFromSemantics;

  @override
  Widget build(BuildContext context) => asset.endsWith('.svg')
      ? SizedBox(
          width: width,
          height: height,
          child: SvgPicture.asset(
            asset,
            width: width,
            height: height,
            fit: fit,
            colorFilter: color == null
                ? null
                : ColorFilter.mode(color!, BlendMode.srcIn),
            excludeFromSemantics: excludeFromSemantics,
          ),
        )
      : Image.asset(
          asset,
          width: width,
          height: height,
          fit: fit,
          color: color,
          excludeFromSemantics: excludeFromSemantics,
        );
}

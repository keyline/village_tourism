import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

class AppImage extends StatelessWidget {
  const AppImage({required this.asset, this.fit = BoxFit.cover, super.key});

  final String asset;
  final BoxFit fit;

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      asset,
      fit: fit,
      excludeFromSemantics: true,
      errorBuilder: (context, error, stackTrace) => const ColoredBox(
        color: AppColors.sage,
        child: Center(
          child: Icon(
            Icons.landscape_outlined,
            color: AppColors.forest,
            size: 32,
          ),
        ),
      ),
    );
  }
}

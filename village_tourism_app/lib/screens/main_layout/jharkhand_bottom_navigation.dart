import 'package:flutter/material.dart';

import '../../widgets/artwork_image.dart';

import '../../theme/app_theme.dart';
import '../../theme/heritage_theme.dart';

class JharkhandBottomNavigation extends StatelessWidget {
  const JharkhandBottomNavigation({
    required this.selectedIndex,
    required this.onDestinationSelected,
    super.key,
  });

  final int selectedIndex;
  final ValueChanged<int> onDestinationSelected;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: const BoxDecoration(
      boxShadow: [
        BoxShadow(
          color: Color(0x29000000),
          offset: Offset(0, -6),
          blurRadius: 11,
        ),
      ],
    ),
    child: HeritagePaper(
      showPattern: false,
      child: SafeArea(
        top: false,
        child: Center(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 516),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final scale = constraints.maxWidth / 430;
                return SizedBox(
                  height: 78 * scale,
                  child: Stack(
                    children: [
                      Positioned.fill(
                        child: ArtworkImage(
                          HeritageIdentity.of(context) == HeritageRegion.odisha
                              ? 'assets/images/xd-odisha-bottom-navigation.svg'
                              : 'assets/images/xd-jharkhand-bottom-navigation.svg',
                          fit: BoxFit.fill,
                        ),
                      ),
                      Material(
                        color: Colors.transparent,
                        child: Stack(
                          children: [
                            // Keep the export's borders and replace its uneven slots.
                            Positioned.fill(
                              top: 6 * scale,
                              bottom: 7 * scale,
                              child: Ink(
                                color: HeritageIdentity.of(context)
                                    .backgroundColor,
                              ),
                            ),
                            for (var divider = 1; divider < 5; divider++)
                              Positioned(
                                left: constraints.maxWidth * divider / 5,
                                top: 14 * scale,
                                bottom: 14 * scale,
                                width: scale,
                                child: ColoredBox(
                                  color: JharkhandColors.primary.withValues(
                                    alpha: .35,
                                  ),
                                ),
                              ),
                            for (final (slot, artwork) in [
                              (
                                1,
                                HeritageIdentity.of(context)
                                    .navigationOrnamentLeft,
                              ),
                              (
                                3,
                                HeritageIdentity.of(context)
                                    .navigationOrnamentRight,
                              ),
                            ])
                              Positioned(
                                left: constraints.maxWidth * slot / 5,
                                width: constraints.maxWidth / 5,
                                top: 0,
                                bottom: 0,
                                child: SizedBox.expand(
                                  key: ValueKey('jharkhand-bottom-slot-$slot'),
                                  child: ExcludeSemantics(
                                    child: Padding(
                                      padding: EdgeInsets.symmetric(
                                        horizontal: 6 * scale,
                                        vertical: 10 * scale,
                                      ),
                                      child: Center(
                                        child: ArtworkImage(
                                          artwork,
                                          width: 64 * scale,
                                          height: 34 * scale,
                                          fit: BoxFit.contain,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            for (final (index, label, icon, slot) in [
                              (0, 'Home', 'home', 0),
                              (1, 'My Activity', 'activity', 2),
                              (2, 'Profile', 'profile', 4),
                            ])
                              Positioned(
                                key: ValueKey('jharkhand-bottom-slot-$slot'),
                                left: constraints.maxWidth * slot / 5,
                                width: constraints.maxWidth / 5,
                                top: 0,
                                bottom: 0,
                                child: Semantics(
                                  key: ValueKey('jharkhand-bottom-$index'),
                                  container: true,
                                  label: label,
                                  button: true,
                                  selected: selectedIndex == index,
                                  onTap: () => onDestinationSelected(index),
                                  child: ExcludeSemantics(
                                    child: InkWell(
                                      onTap: () => onDestinationSelected(index),
                                      child: Padding(
                                        padding: EdgeInsets.symmetric(
                                          horizontal: 6 * scale,
                                        ),
                                        child: Stack(
                                          children: [
                                            Positioned(
                                              left: 0,
                                              right: 0,
                                              top: 10 * scale,
                                              height: 32 * scale,
                                              child: Center(
                                                child: Container(
                                                  width: 32 * scale,
                                                  decoration: BoxDecoration(
                                                    color:
                                                        selectedIndex == index
                                                        ? JharkhandColors
                                                              .primary
                                                        : HeritageIdentity.of(
                                                            context,
                                                          ).backgroundColor,
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                          100,
                                                        ),
                                                  ),
                                                  child: Center(
                                                    child: ArtworkImage(
                                                      'assets/images/xd-jharkhand-$icon.svg',
                                                      width: 22 * scale,
                                                      height: 22 * scale,
                                                      fit: BoxFit.contain,
                                                      color:
                                                          selectedIndex == index
                                                          ? Colors.white
                                                          : JharkhandColors
                                                                .primary,
                                                      excludeFromSemantics:
                                                          true,
                                                    ),
                                                  ),
                                                ),
                                              ),
                                            ),
                                            Positioned(
                                              left: 0,
                                              right: 0,
                                              top: 42 * scale,
                                              child: Text(
                                                label,
                                                textAlign: TextAlign.center,
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: TextStyle(
                                                  fontFamily: AppTheme
                                                      .jharkhandFontFamily,
                                                  fontSize: 13 * scale,
                                                  height: 17 / 13,
                                                  fontWeight:
                                                      selectedIndex == index
                                                      ? FontWeight.w700
                                                      : FontWeight.w500,
                                                  color: selectedIndex == index
                                                      ? JharkhandColors.primary
                                                      : JharkhandColors.muted,
                                                ),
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
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ),
      ),
    ),
  );
}

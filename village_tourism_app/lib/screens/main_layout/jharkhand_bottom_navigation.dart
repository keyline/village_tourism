import 'package:flutter/material.dart';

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
                  child: Ink(
                    decoration: const BoxDecoration(
                      image: DecorationImage(
                        image: AssetImage(
                          'assets/images/xd-jharkhand-bottom-navigation.png',
                        ),
                        fit: BoxFit.fill,
                      ),
                    ),
                    child: Stack(
                      children: [
                        for (final (index, label, left, width) in [
                          (0, 'Home', 0.0, 79.0),
                          (1, 'My Activity', 176.0, 81.0),
                          (2, 'Profile', 352.0, 78.0),
                        ])
                          Positioned(
                            left: left * scale,
                            width: width * scale,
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
                                  child: Stack(
                                    children: [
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
                                            fontFamily:
                                                AppTheme.jharkhandFontFamily,
                                            fontSize: 13 * scale,
                                            height: 17 / 13,
                                            fontWeight: FontWeight.w500,
                                            color: JharkhandColors.primary,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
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

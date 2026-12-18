import 'package:flutter/material.dart';

import '../../../models/tourist_listing.dart';
import '../../../theme/app_theme.dart';
import '../../../theme/heritage_theme.dart';

class ExploreListingTabs extends StatelessWidget {
  const ExploreListingTabs({
    required this.selected,
    required this.onSelected,
    this.totals = const {},
    super.key,
  });

  final ExploreTab selected;
  final ValueChanged<ExploreTab> onSelected;
  final Map<ExploreTab, int> totals;

  @override
  Widget build(BuildContext context) {
    final isJharkhand = HeritageIdentity.of(context).usesXdDesign;
    final duration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 300);
    final labelStyle = Theme.of(context).textTheme.labelLarge!
        .copyWith(fontWeight: FontWeight.w700, height: 1.25, letterSpacing: 0);
    return LayoutBuilder(
      builder: (context, constraints) {
        final scale = (constraints.maxWidth / 391).clamp(.65, 1.6);
        final style = isJharkhand
            ? labelStyle.copyWith(
                fontSize: 15 * scale,
                fontWeight: FontWeight.w500,
              )
            : labelStyle;
        const horizontalPadding = 6.0;
        final naturalWidths = [
          for (final tab in ExploreTab.values)
            _labelWidth(context, _label(tab, isJharkhand), style) +
                2 * horizontalPadding,
        ];
        final naturalWidth = naturalWidths.reduce((sum, width) => sum + width);
        final widths = [
          for (final width in naturalWidths)
            naturalWidth > constraints.maxWidth
                ? constraints.maxWidth * width / naturalWidth
                : width +
                      (constraints.maxWidth - naturalWidth) /
                          naturalWidths.length,
        ];
        final labelWidths = [
          for (final tab in ExploreTab.values)
            _labelWidth(
              context,
              _label(tab, isJharkhand),
              style,
            ).clamp(0.0, widths[tab.index] - 2 * horizontalPadding),
        ];
        return DecoratedBox(
          key: const Key('explore-tabs'),
          decoration: BoxDecoration(
            border: isJharkhand
                ? null
                : Border(
                    bottom: BorderSide(
                      color: AppColors.forTheme(context, AppColors.line),
                    ),
                  ),
          ),
          child: Stack(
            children: [
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final tab in ExploreTab.values)
                      SizedBox(
                        width: widths[tab.index],
                        child: Semantics(
                          button: true,
                          selected: selected == tab,
                          child: Material(
                            key: Key('explore-tab-surface-${tab.name}'),
                            color: Colors.transparent,
                            child: InkWell(
                              key: Key('explore-tab-${tab.name}'),
                              onTap: () => onSelected(tab),
                              borderRadius: BorderRadius.circular(6),
                              child: Container(
                                alignment: Alignment.center,
                                constraints: const BoxConstraints(
                                  minHeight: 48,
                                ),
                                padding: EdgeInsets.symmetric(
                                  horizontal: horizontalPadding,
                                  vertical: 13,
                                ),
                                decoration: BoxDecoration(
                                  border: isJharkhand
                                      ? null
                                      : Border(
                                          bottom: BorderSide(
                                            color: selected == tab
                                                ? _color(context, tab)
                                                : Colors.transparent,
                                            width: 3,
                                          ),
                                        ),
                                ),
                                child: isJharkhand
                                    ? TweenAnimationBuilder<double>(
                                        duration: duration,
                                        curve: Curves.easeOut,
                                        tween: Tween(
                                          end: selected == tab ? 1 : 0,
                                        ),
                                        builder: (context, value, child) =>
                                            Transform.translate(
                                              offset: Offset(
                                                0,
                                                -3 * scale * value,
                                              ),
                                              child: Text(
                                                _label(tab, isJharkhand),
                                                semanticsLabel: _semanticsLabel(
                                                  tab,
                                                ),
                                                textAlign: TextAlign.center,
                                                style: style.copyWith(
                                                  color: JharkhandColors.primary
                                                      .withValues(
                                                        alpha: .6 + .4 * value,
                                                      ),
                                                ),
                                              ),
                                            ),
                                      )
                                    : Text(
                                        _label(tab, isJharkhand),
                                        semanticsLabel: _semanticsLabel(tab),
                                        textAlign: TextAlign.center,
                                        style: labelStyle.copyWith(
                                          color: _color(context, tab),
                                          fontWeight: selected == tab
                                              ? FontWeight.w700
                                              : FontWeight.w500,
                                        ),
                                      ),
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              if (isJharkhand)
                AnimatedPositioned(
                  key: const Key('explore-tab-indicator'),
                  duration: duration,
                  curve: Curves.easeOut,
                  left:
                      widths
                          .take(selected.index)
                          .fold<double>(0, (sum, width) => sum + width) +
                      (widths[selected.index] - labelWidths[selected.index]) /
                          2,
                  bottom: 0,
                  width: labelWidths[selected.index],
                  height: 6 * scale,
                  child: IgnorePointer(
                    child: CustomPaint(painter: _TabIndicatorPainter(scale)),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  double _labelWidth(BuildContext context, String label, TextStyle style) {
    final painter = TextPainter(
      text: TextSpan(text: label, style: style),
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
    )..layout();
    final width = painter.width;
    painter.dispose();
    return width;
  }

  String _label(ExploreTab tab, bool isJharkhand) {
    return switch (tab) {
      ExploreTab.experience => 'Experiences',
      ExploreTab.accommodation =>
        isJharkhand ? 'Accommodations' : 'Accommodation',
      ExploreTab.events => 'Events',
    };
  }

  String _semanticsLabel(ExploreTab tab) => totals[tab] != null
      ? '${tab.label}, ${totals[tab]} ${totals[tab] == 1 ? 'listing' : 'listings'}'
      : tab.label;

  Color _color(BuildContext context, ExploreTab tab) => switch (tab) {
    ExploreTab.experience => Theme.of(context).colorScheme.primary,
    ExploreTab.accommodation => AppColors.forTheme(context, AppColors.ochre),
    ExploreTab.events => AppColors.forTheme(context, AppColors.terracotta),
  };
}

class _TabIndicatorPainter extends CustomPainter {
  const _TabIndicatorPainter(this.scale);

  final double scale;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = JharkhandColors.primary
      ..strokeWidth = 2 * scale
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
      Offset(scale, scale),
      Offset(size.width - scale, scale),
      paint,
    );
    canvas.drawPath(
      Path()
        ..moveTo(size.width / 2 - 5 * scale, scale)
        ..lineTo(size.width / 2 + 5 * scale, scale)
        ..lineTo(size.width / 2, size.height)
        ..close(),
      paint,
    );
  }

  @override
  bool shouldRepaint(_TabIndicatorPainter oldDelegate) =>
      oldDelegate.scale != scale;
}

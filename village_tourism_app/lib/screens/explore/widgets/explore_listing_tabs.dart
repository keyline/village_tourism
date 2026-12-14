import 'package:flutter/material.dart';

import '../../../models/tourist_listing.dart';
import '../../../theme/app_theme.dart';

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
    final labelStyle = Theme.of(context).textTheme.labelLarge!
        .copyWith(fontWeight: FontWeight.w700, height: 1.25, letterSpacing: 0);
    final widths = [
      for (final tab in ExploreTab.values)
        _labelWidth(context, _label(tab), labelStyle) + 20,
    ];
    return LayoutBuilder(
      builder: (context, constraints) {
        final extraWidth =
            ((constraints.maxWidth -
                        widths.reduce((total, width) => total + width)) /
                    widths.length)
                .clamp(0.0, double.infinity);
        return DecoratedBox(
          decoration: const BoxDecoration(
            border: Border(bottom: BorderSide(color: AppColors.line)),
          ),
          child: SingleChildScrollView(
            key: const Key('explore-tabs'),
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final tab in ExploreTab.values)
                  SizedBox(
                    width: widths[tab.index] + extraWidth,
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
                            constraints: const BoxConstraints(minHeight: 48),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 13,
                            ),
                            decoration: BoxDecoration(
                              border: Border(
                                bottom: BorderSide(
                                  color: selected == tab
                                      ? _color(tab)
                                      : Colors.transparent,
                                  width: 3,
                                ),
                              ),
                            ),
                            child: Text(
                              _label(tab),
                              semanticsLabel: totals[tab] != null
                                  ? '${tab.label}, ${totals[tab]} ${totals[tab] == 1 ? 'listing' : 'listings'}'
                                  : tab.label,
                              textAlign: TextAlign.center,
                              maxLines: 1,
                              style: labelStyle.copyWith(
                                color: _color(tab),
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

  String _label(ExploreTab tab) {
    final label = switch (tab) {
      ExploreTab.experience => 'Experiences',
      ExploreTab.accommodation => 'Accommodation',
      ExploreTab.events => 'Events',
    };
    return totals[tab] != null ? '$label (${totals[tab]})' : label;
  }

  Color _color(ExploreTab tab) => switch (tab) {
    ExploreTab.experience => AppColors.forest,
    ExploreTab.accommodation => const Color(0xFF285F83),
    ExploreTab.events => AppColors.terracotta,
  };
}

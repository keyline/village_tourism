import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/app_session_provider.dart';
import '../providers/tourist_catalog_provider.dart';
import '../providers/villager_onboarding_provider.dart';
import '../widgets/notifications_button.dart';
import '../widgets/artwork_image.dart';
import 'app_theme.dart';

enum HeritageRegion {
  neutral,
  odisha,
  jharkhand;

  bool get usesXdDesign => this != neutral;

  static HeritageRegion fromState(String? state) =>
      switch (state?.trim().toLowerCase()) {
        'odisha' => odisha,
        'jharkhand' => jharkhand,
        _ => neutral,
      };

  String? get label => switch (this) {
    neutral => null,
    odisha => 'Odisha',
    jharkhand => 'Jharkhand',
  };

  Color get highlightColor => switch (this) {
    neutral => AppColors.lotus,
    odisha || jharkhand => JharkhandColors.highlight,
  };

  Color get primaryColor => switch (this) {
    neutral => AppColors.forest,
    odisha || jharkhand => JharkhandColors.primary,
  };

  Color get backgroundColor => switch (this) {
    odisha => const Color(0xFFF0EFE4),
    neutral => AppColors.background,
    jharkhand => JharkhandColors.background,
  };

  Color get searchFillColor => Colors.white;

  Color get searchBorderColor => primaryColor;

  String? get borderAsset => switch (this) {
    neutral => null,
    odisha => 'assets/images/heritage-odisha.png',
    jharkhand => 'assets/images/heritage-jharkhand.png',
  };

  String? get headerAsset => switch (this) {
    neutral => null,
    odisha => 'assets/images/xd-odisha-header.svg',
    jharkhand => 'assets/images/xd-jharkhand-header.webp',
  };

  String get navigationOrnamentLeft => this == odisha
      ? 'assets/images/xd-odisha-nav-ornament-left.svg'
      : 'assets/images/xd-jharkhand-nav-birds-left.svg';

  String get navigationOrnamentRight => this == odisha
      ? 'assets/images/xd-odisha-nav-ornament-right.svg'
      : 'assets/images/xd-jharkhand-nav-birds-right.svg';
}

/// Visual identity follows the existing location; it never changes a filter.
class HeritageTheme extends StatelessWidget {
  const HeritageTheme({required this.child, super.key});

  final Widget child;

  static HeritageRegion selectedRegion(BuildContext context) {
    final isVillager = context.select<AppSessionProvider, bool>(
      (session) => session.isVillager,
    );
    final state = isVillager
        ? context.select<VillagerOnboardingProvider, String?>(
            (owner) => owner.draft?.state?.label,
          )
        : context.select<TouristCatalogProvider, String?>(
            (catalog) => catalog.directory.state?.label,
          );
    return HeritageRegion.fromState(state);
  }

  @override
  Widget build(BuildContext context) =>
      HeritageIdentity(region: selectedRegion(context), child: child);
}

class HeritageIdentity extends InheritedWidget {
  const HeritageIdentity({
    required this.region,
    required super.child,
    super.key,
  });

  final HeritageRegion region;

  static HeritageRegion of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<HeritageIdentity>()?.region ??
      HeritageRegion.neutral;

  @override
  bool updateShouldNotify(HeritageIdentity oldWidget) =>
      region != oldWidget.region;
}

class HeritagePaper extends StatelessWidget {
  const HeritagePaper({
    required this.child,
    this.backgroundColor,
    this.showPattern = true,
    super.key,
  });

  final Widget child;
  final Color? backgroundColor;
  final bool showPattern;

  @override
  Widget build(BuildContext context) => Material(
    color: backgroundColor ?? Theme.of(context).scaffoldBackgroundColor,
    child: Ink(
      decoration: BoxDecoration(
        image: showPattern && HeritageIdentity.of(context).usesXdDesign
            ? DecorationImage(
                image: ExactAssetImage(
                  HeritageIdentity.of(context) == HeritageRegion.odisha
                      ? 'assets/images/xd-odisha-watermark.png'
                      : 'assets/images/xd-jharkhand-watermark.png',
                  scale: 3,
                ),
                repeat: ImageRepeat.repeat,
                fit: BoxFit.none,
              )
            : null,
      ),
      child: child,
    ),
  );
}

class HeritageScaffold extends StatelessWidget {
  const HeritageScaffold({
    this.appBar,
    this.body,
    this.bottomNavigationBar,
    super.key,
  });

  final PreferredSizeWidget? appBar;
  final Widget? body;
  final Widget? bottomNavigationBar;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: appBar,
    body: body == null
        ? null
        : Stack(
            fit: StackFit.expand,
            children: [
              HeritagePaper(child: body!),
              if (appBar == null && HeritageIdentity.of(context).usesXdDesign)
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  height: MediaQuery.paddingOf(context).top,
                  child: const ColoredBox(
                    key: Key('heritage-status-bar'),
                    color: Colors.white,
                  ),
                ),
            ],
          ),
    bottomNavigationBar: bottomNavigationBar,
  );
}

class HeritageHeaderArtwork extends StatelessWidget {
  const HeritageHeaderArtwork({super.key});

  @override
  Widget build(BuildContext context) {
    final region = HeritageIdentity.of(context);
    final asset = region.headerAsset;
    if (asset == null) return const SizedBox.shrink();
    return ExcludeSemantics(
      child: IgnorePointer(child: ArtworkImage(asset, fit: BoxFit.contain)),
    );
  }
}

class HeritageHeaderBorder extends StatelessWidget {
  const HeritageHeaderBorder({super.key});

  @override
  Widget build(BuildContext context) => ArtworkImage(
    'assets/images/xd-jharkhand-search-top.svg',
    width: double.infinity,
    height: AppTheme.headerBorderHeight,
    fit: BoxFit.fill,
    excludeFromSemantics: true,
  );
}

class HeritageAppBarBackground extends StatelessWidget {
  const HeritageAppBarBackground({super.key});

  @override
  Widget build(BuildContext context) {
    final region = HeritageIdentity.of(context);
    return HeritagePaper(
      backgroundColor: region.usesXdDesign ? Colors.white : null,
      showPattern: !region.usesXdDesign,
      child: Stack(
        children: [
          if (region.usesXdDesign)
            const Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: HeritageHeaderBorder(),
            ),
        ],
      ),
    );
  }
}

List<Widget>? heritageAppBarActions(
  BuildContext context, {
  List<Widget>? actions,
  bool showNotifications = true,
}) {
  final region = HeritageIdentity.of(context);
  if (!region.usesXdDesign) {
    return [...?actions, if (showNotifications) const NotificationsButton()];
  }
  final artworkWidth = region == HeritageRegion.odisha
      ? (AppTheme.odishaHeaderArtworkWidth /
                MediaQuery.textScalerOf(context).scale(1))
            .clamp(0.0, AppTheme.odishaHeaderArtworkWidth)
      : 82.0;
  return [
    SizedBox(
      width: artworkWidth,
      child: Align(
        alignment: Alignment.bottomCenter,
        child: Padding(
          padding: EdgeInsets.only(
            bottom:
                AppTheme.headerBorderHeight +
                (region == HeritageRegion.odisha
                    ? 0
                    : AppTheme.jharkhandHeaderArtworkGap),
          ),
          child: SizedBox(
            height: region == HeritageRegion.odisha
                ? artworkWidth *
                      AppTheme.odishaHeaderArtworkHeight /
                      AppTheme.odishaHeaderArtworkWidth
                : AppTheme.jharkhandHeaderArtworkHeight,
            child: const HeritageHeaderArtwork(),
          ),
        ),
      ),
    ),
    SizedBox(
      width: 58,
      child: showNotifications
          ? const Center(child: NotificationsButton())
          : null,
    ),
    ...?actions,
  ];
}

class HeritageBorder extends StatelessWidget {
  const HeritageBorder({this.height, super.key});

  final double? height;

  @override
  Widget build(BuildContext context) {
    final region = HeritageIdentity.of(context);
    final asset = region.borderAsset;
    // The source images include transparent space above and below the artwork.
    final (top, bottom) = region == HeritageRegion.jharkhand
        ? (255.0, 490.0)
        : (252.0, 435.0);
    return ExcludeSemantics(
      child: IgnorePointer(
        child: height == null && asset != null
            ? ClipRect(
                child: Align(
                  heightFactor: (bottom - top) / 724,
                  alignment: Alignment(0, 2 * top / (724 - bottom + top) - 1),
                  child: Image.asset(
                    asset,
                    width: double.infinity,
                    fit: BoxFit.fitWidth,
                  ),
                ),
              )
            : SizedBox(
                height: height,
                width: double.infinity,
                child: asset == null
                    ? Center(child: Container(height: 1, color: AppColors.line))
                    : Image.asset(asset, fit: BoxFit.cover),
              ),
      ),
    );
  }
}

class HeritageNavigation extends StatelessWidget {
  const HeritageNavigation({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) => HeritagePaper(
    showPattern: !HeritageIdentity.of(context).usesXdDesign,
    child: SafeArea(
      top: false,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Divider(height: 1),
          Stack(
            children: [
              NavigationBarTheme(
                data: NavigationBarTheme.of(context)
                    .copyWith(backgroundColor: Colors.transparent),
                child: child,
              ),
              if (HeritageIdentity.of(context).usesXdDesign &&
                  child is NavigationBar)
                Positioned.fill(
                  child: IgnorePointer(
                    child: ExcludeSemantics(
                      child: LayoutBuilder(
                        builder: (context, constraints) => Stack(
                          children: [
                            for (
                              var index = 1;
                              index <
                                  (child as NavigationBar).destinations.length;
                              index++
                            )
                              Positioned(
                                left:
                                    constraints.maxWidth *
                                        index /
                                        (child as NavigationBar)
                                            .destinations
                                            .length -
                                    19,
                                top: 8,
                                width: 38,
                                height: 34,
                                child: ArtworkImage(
                                  index.isOdd
                                      ? HeritageIdentity.of(context)
                                            .navigationOrnamentLeft
                                      : HeritageIdentity.of(context)
                                            .navigationOrnamentRight,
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
        ],
      ),
    ),
  );
}

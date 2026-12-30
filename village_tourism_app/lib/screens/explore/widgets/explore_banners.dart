import 'dart:async';

import 'package:flutter/material.dart';

import '../../../widgets/artwork_image.dart';

import '../../../theme/app_theme.dart';
import '../../../theme/heritage_theme.dart';

import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../models/app_banner.dart';
import '../../../navigator/app_routes.dart';
import '../../../providers/tourist_catalog_provider.dart';
import '../../../widgets/app_image.dart';
import 'jharkhand_banner_slide.dart';

class ExploreBanners extends StatelessWidget {
  const ExploreBanners({super.key});

  @override
  Widget build(BuildContext context) {
    final catalog = context.watch<TouristCatalogProvider>();
    if (catalog.banners.isEmpty) {
      if (catalog.isLoadingBanners) {
        return const Padding(
          padding: EdgeInsets.symmetric(vertical: 12),
          child: LinearProgressIndicator(minHeight: 2),
        );
      }
      if (catalog.bannersError != null) {
        return TextButton.icon(
          onPressed: () => catalog.loadBanners(force: true),
          icon: const Icon(Icons.refresh, size: 18),
          label: const Text('Retry banners'),
        );
      }
      return const SizedBox.shrink();
    }
    return _BannerCarousel(
      key: ObjectKey(catalog.banners),
      banners: catalog.banners,
    );
  }
}

class _BannerCarousel extends StatefulWidget {
  const _BannerCarousel({required this.banners, super.key});
  final List<AppBanner> banners;

  @override
  State<_BannerCarousel> createState() => _ExploreBannersState();
}

class _ExploreBannersState extends State<_BannerCarousel>
    with WidgetsBindingObserver {
  final _controller = PageController(keepPage: false);
  final _touches = <int>{};
  Timer? _timer;
  int _page = 0;
  bool _visible = false;
  bool _motionAllowed = true;
  bool _appActive = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    final lifecycle = WidgetsBinding.instance.lifecycleState;
    _appActive = lifecycle == null || lifecycle == AppLifecycleState.resumed;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _visible =
        TickerMode.valuesOf(context).enabled &&
        (ModalRoute.isCurrentOf(context) ?? true);
    _motionAllowed =
        !MediaQuery.disableAnimationsOf(context) &&
        !MediaQuery.accessibleNavigationOf(context);
    _scheduleRotation();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _appActive = state == AppLifecycleState.resumed;
    _scheduleRotation();
  }

  void _scheduleRotation() {
    _timer?.cancel();
    if (!mounted ||
        !_visible ||
        !_motionAllowed ||
        !_appActive ||
        _touches.isNotEmpty ||
        widget.banners.length < 2) {
      return;
    }
    _timer = Timer(const Duration(seconds: 5), _nextBanner);
  }

  void _nextBanner() {
    _timer?.cancel();
    if (!_controller.hasClients) return;
    final nextPage = (_page + 1) % widget.banners.length;
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.jumpToPage(nextPage);
      return;
    }
    _controller.animateToPage(
      nextPage,
      duration: const Duration(milliseconds: 350),
      curve: Curves.easeInOut,
    );
  }

  void _releasePointer(int pointer) {
    _touches.remove(pointer);
    _scheduleRotation();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final isJharkhand = HeritageIdentity.of(context).usesXdDesign;
    return Listener(
      onPointerDown: (event) {
        _touches.add(event.pointer);
        _timer?.cancel();
      },
      onPointerUp: (event) => _releasePointer(event.pointer),
      onPointerCancel: (event) => _releasePointer(event.pointer),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final scale = (constraints.maxWidth / 430).clamp(.65, 1.6);
          return SizedBox(
            height: isJharkhand ? 267 * scale : 252,
            child: Stack(
              children: [
                PageView.builder(
                  key: const Key('explore-banners'),
                  controller: _controller,
                  itemCount: widget.banners.length,
                  onPageChanged: (page) {
                    setState(() => _page = page);
                    _scheduleRotation();
                  },
                  itemBuilder: (context, index) {
                    final banner = widget.banners[index];
                    if (isJharkhand) {
                      return JharkhandBannerSlide(
                        key: ValueKey('explore-banner-$index'),
                        banner: banner,
                        scale: scale,
                        onTap: () => banner.destination == 'villages'
                            ? context.pushNamed(AppRoutes.villages)
                            : context.pushNamed(
                                AppRoutes.search,
                                queryParameters: {
                                  'module': banner.destination,
                                  'q': '',
                                },
                              ),
                      );
                    }
                    return Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 1),
                      child: Material(
                        clipBehavior: Clip.antiAlias,
                        borderRadius: BorderRadius.circular(6),
                        color: JharkhandColors.primary,
                        child: InkWell(
                          key: ValueKey('explore-banner-$index'),
                          onTap: () => banner.destination == 'villages'
                              ? context.pushNamed(AppRoutes.villages)
                              : context.pushNamed(
                                  AppRoutes.search,
                                  queryParameters: {
                                    'module': banner.destination,
                                    'q': '',
                                  },
                                ),
                          child: Stack(
                            fit: StackFit.expand,
                            children: [
                              AppImage(asset: banner.imageUrl, thumbnail: true),
                              DecoratedBox(
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    begin: Alignment.centerLeft,
                                    end: Alignment.centerRight,
                                    colors: const [
                                      Color(0xF0492713),
                                      Color(0x66492713),
                                    ],
                                  ),
                                ),
                              ),
                              Padding(
                                padding: const EdgeInsets.fromLTRB(
                                  20,
                                  20,
                                  20,
                                  30,
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Padding(
                                      padding: const EdgeInsets.only(right: 32),
                                      child: Text(
                                        banner.eyebrow,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: text.labelSmall?.copyWith(
                                          color: const Color(0xFFF0D6A4),
                                          fontSize: 9,
                                          letterSpacing: 1.5,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 10),
                                    Text(
                                      banner.title,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: text.titleLarge?.copyWith(
                                        color: Colors.white,
                                        fontSize: 27,
                                        height: 1.15,
                                      ),
                                    ),
                                    const SizedBox(height: 7),
                                    Text(
                                      banner.tagline,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: text.bodySmall?.copyWith(
                                        color: const Color(0xFFF1F1E9),
                                      ),
                                    ),
                                    const Spacer(),
                                    Container(
                                      margin: const EdgeInsets.only(right: 32),
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 14,
                                        vertical: 9,
                                      ),
                                      decoration: BoxDecoration(
                                        color: HeritageIdentity.of(context)
                                            .highlightColor,
                                        borderRadius: BorderRadius.circular(24),
                                        border: Border.all(
                                          color: AppColors.forTheme(
                                            context,
                                            AppColors.gold,
                                          ),
                                        ),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Flexible(
                                            child: Text(
                                              banner.buttonText,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: text.labelLarge?.copyWith(
                                                color: Theme.of(context)
                                                    .colorScheme
                                                    .primary,
                                              ),
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                          Icon(
                                            Icons.arrow_forward_rounded,
                                            size: 16,
                                            color: Theme.of(context)
                                                .colorScheme
                                                .primary,
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
                if (isJharkhand)
                  Positioned(
                    top: 142 * scale,
                    right: 16 * scale,
                    width: 139 * scale,
                    height: 124 * scale,
                    child: IgnorePointer(
                      child: ArtworkImage(
                        HeritageIdentity.of(context) == HeritageRegion.odisha
                            ? 'assets/images/xd-odisha-wheel.png'
                            : 'assets/images/xd-jharkhand-elephant.webp',
                        fit: BoxFit.contain,
                        excludeFromSemantics: true,
                      ),
                    ),
                  ),
                if (widget.banners.length > 1)
                  Positioned(
                    top: isJharkhand ? 5 * scale : 2,
                    right: isJharkhand ? 14 * scale : 2,
                    child: IconButton(
                      tooltip: 'Next banner',
                      onPressed: _nextBanner,
                      icon: Icon(
                        Icons.arrow_forward_rounded,
                        size: isJharkhand ? 22 * scale : 18,
                        color: Colors.white,
                      ),
                    ),
                  ),
                Positioned(
                  bottom: isJharkhand ? 49 * scale : 22,
                  left: isJharkhand ? 32 * scale : null,
                  right: isJharkhand ? null : 18,
                  child: Semantics(
                    label: 'Banner ${_page + 1} of ${widget.banners.length}',
                    liveRegion: true,
                    child: Row(
                      spacing: isJharkhand ? 2 * scale : 4,
                      children: [
                        for (
                          var index = 0;
                          index < widget.banners.length;
                          index++
                        )
                          Container(
                            height: isJharkhand ? 6 * scale : 5,
                            width: isJharkhand
                                ? (index == _page ? 21 : 6) * scale
                                : index == _page
                                ? 18
                                : 5,
                            decoration: BoxDecoration(
                              color: index == _page
                                  ? Colors.white
                                  : Colors.white54,
                              borderRadius: BorderRadius.circular(3),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

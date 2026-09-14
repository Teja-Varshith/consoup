import 'dart:async';

import 'package:awesome_snackbar_content/awesome_snackbar_content.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:indian_constitution/home/model/home_banner.dart';
import 'package:indian_constitution/home/view/banner_card.dart';
import 'package:indian_constitution/home/view/banner_top_bar.dart';
import 'package:indian_constitution/main.dart';
import 'package:indian_constitution/providers.dart';
import 'package:indian_constitution/routes.dart';

/// The auto-advancing banner carousel at the top of the home screen.
///
/// Runs to the very top of the screen, under the status bar — an
/// [AnnotatedRegion] hands the system bar transparency and light icons for as
/// long as a banner sits beneath it, so the clock and battery read as part of
/// the banner instead of a strip of chrome above it.
///
/// Content comes from [homeBannersProvider], which falls back to bundled
/// defaults — so this widget has no loading or error state to render.
class BannerCarousel extends ConsumerStatefulWidget {
  const BannerCarousel({super.key});

  @override
  ConsumerState<BannerCarousel> createState() => _BannerCarouselState();
}

class _BannerCarouselState extends ConsumerState<BannerCarousel> {
  /// The [PageView] is unbounded in both directions and indexes its items
  /// modulo the banner count, so the carousel loops seamlessly instead of
  /// rewinding through every slide when it passes the last one. Starting far
  /// from zero leaves room to swipe backwards too.
  static const _initialPage = 10000;

  static const _autoAdvance = Duration(seconds: 5);
  static const _slide = Duration(milliseconds: 550);

  /// How far the CTA pill hangs below the banner's bottom edge.
  static const _ctaOverhang = 23.0;
  static const _ctaHeight = 46.0;

  /// Breathing room under the overhanging pill.
  static const _bottomGap = 12.0;

  /// Status-bar icons are drawn light while a banner is under them. Every
  /// [BannerPalette] is dark enough for that to hold.
  static const _bannerOverlay = SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.light,
    statusBarBrightness: Brightness.dark,
  );

  final _controller = PageController(initialPage: _initialPage);
  Timer? _timer;
  int _page = _initialPage;
  int _bannerCount = 0;

  @override
  void dispose() {
    _timer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  void _startTimer() {
    _timer?.cancel();
    // Nothing to advance to with a single banner.
    if (_bannerCount < 2) return;

    _timer = Timer.periodic(_autoAdvance, (_) {
      if (!mounted || !_controller.hasClients) return;
      _controller.nextPage(duration: _slide, curve: Curves.easeOutCubic);
    });
  }

  void _stopTimer() {
    _timer?.cancel();
    _timer = null;
  }

  /// Keeps the timer in step with a banner list that arrives after first
  /// build — Firestore replacing the defaults — and resets the position so
  /// the visible slide does not silently become a different banner.
  void _onBannersChanged(int count) {
    final countChanged = count != _bannerCount;
    _bannerCount = count;

    if (countChanged) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || !_controller.hasClients) return;
        _controller.jumpToPage(_initialPage);
        setState(() => _page = _initialPage);
      });
    }

    if (_timer == null && count > 1) _startTimer();
    if (count < 2) _stopTimer();
  }

  void _openBanner(HomeBanner banner) {
    final route = banner.ctaRoute;

    // A route typed into the Firebase console is untrusted — navigating to
    // one that does not exist would drop the user on go_router's error page.
    if (route != null && AppRoute.known.contains(route)) {
      context.go(route);
      return;
    }

    showSnackbar(
      banner.title,
      'This section is still being built. It will open here soon.',
      ContentType.help,
    );
  }

  @override
  Widget build(BuildContext context) {
    final banners = ref.watch(homeBannersProvider);
    _onBannersChanged(banners.length);

    if (banners.isEmpty) return const SizedBox.shrink();

    final width = MediaQuery.sizeOf(context).width;
    // The banner starts at the physical top of the screen, so it has to be
    // tall enough to give back the height the status bar takes from it.
    final topInset = MediaQuery.paddingOf(context).top;
    // The floor allows for the top bar overlaid on the banner: it takes
    // BannerTopBar.reserved off the top of the text column, and at the old
    // 178 the subtitle started clipping on the narrowest phones.
    final bannerHeight = topInset + (width * 0.58).clamp(196.0, 230.0);
    final current = banners[_page % banners.length];

    return SizedBox(
      height: bannerHeight + _ctaOverhang + _bottomGap,
      child: Stack(
        children: [
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: bannerHeight,
            child: AnnotatedRegion<SystemUiOverlayStyle>(
              value: _bannerOverlay,
              child: NotificationListener<ScrollNotification>(
                // A swipe should not fight the timer: pause while the user is
                // driving and pick back up once the page settles.
                onNotification: (notification) {
                  if (notification is ScrollStartNotification) {
                    _stopTimer();
                  } else if (notification is ScrollEndNotification) {
                    _startTimer();
                  }
                  return false;
                },
                child: PageView.builder(
                  controller: _controller,
                  onPageChanged: (page) => setState(() => _page = page),
                  itemBuilder: (context, index) {
                    final banner = banners[index % banners.length];
                    return GestureDetector(
                      onTap: () => _openBanner(banner),
                      child: BannerCard(banner: banner, topInset: topInset),
                    );
                  },
                ),
              ),
            ),
          ),

          // Wordmark and chrome, floated over the slides. Fixed for the same
          // reason the pill below is: the branding does not belong to any one
          // banner, so it must not travel with them.
          Positioned(
            top: topInset + BannerTopBar.gap,
            left: 16,
            right: 16,
            height: BannerTopBar.height,
            child: const BannerTopBar(),
          ),

          // The pill straddles the banner's bottom edge and stays put while
          // slides move behind it, so only its label needs to change.
          Positioned(
            top: bannerHeight - _ctaOverhang,
            left: 0,
            right: 0,
            height: _ctaHeight,
            child: Center(
              child: _BannerCta(
                label: current.ctaLabel,
                maxWidth: width * 0.66,
                onTap: () => _openBanner(current),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// The call to action: black pill, white hairline border, and a white glow
/// that breathes. Monochrome on purpose — it reads the same over every
/// [BannerPalette] and over the parchment page it half-covers.
class _BannerCta extends StatefulWidget {
  final String label;
  final double maxWidth;
  final VoidCallback onTap;

  const _BannerCta({
    required this.label,
    required this.maxWidth,
    required this.onTap,
  });

  @override
  State<_BannerCta> createState() => _BannerCtaState();
}

class _BannerCtaState extends State<_BannerCta>
    with SingleTickerProviderStateMixin {
  late final AnimationController _glow = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1900),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _glow.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final shape = BorderRadius.circular(100);

    return AnimatedBuilder(
      animation: _glow,
      builder: (context, child) {
        final t = Curves.easeInOut.transform(_glow.value);

        return DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: shape,
            boxShadow: [
              // The glow itself.
              BoxShadow(
                color: Colors.white.withValues(alpha: 0.16 + 0.26 * t),
                blurRadius: 9 + 11 * t,
                spreadRadius: 0.5 + 1.5 * t,
              ),
              // Grounds the pill where it overhangs onto the pale page, which
              // a white glow alone cannot do.
              const BoxShadow(
                color: Color(0x40000000),
                blurRadius: 14,
                offset: Offset(0, 5),
              ),
            ],
          ),
          child: child,
        );
      },
      child: Material(
        color: Colors.black,
        clipBehavior: Clip.antiAlias,
        shape: StadiumBorder(
          side: BorderSide(
            color: Colors.white.withValues(alpha: 0.9),
            width: 1.4,
          ),
        ),
        child: InkWell(
          onTap: widget.onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 12),
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: widget.maxWidth),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Flexible(
                    // The label is authored in the Firebase console, so a long
                    // one is cut rather than allowed to stretch the pill off
                    // the screen.
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 250),
                      child: Text(
                        widget.label,
                        key: ValueKey(widget.label),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        softWrap: false,
                        style: Theme.of(context).textTheme.labelLarge?.copyWith(
                          color: Colors.white,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  const Icon(
                    Icons.chevron_right_rounded,
                    size: 12,
                    color: Colors.white,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

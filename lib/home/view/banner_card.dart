import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:indian_constitution/home/model/home_banner.dart';
import 'package:indian_constitution/home/view/banner_backdrop.dart';
import 'package:indian_constitution/home/view/banner_top_bar.dart';

/// One slide of the home carousel.
///
/// Layered back to front: gradient, watermark, artwork bleeding off the right
/// edge, then the text. The rule along the bottom — a lightened shade of the
/// banner's own colour — is what separates it from the parchment page below.
class BannerCard extends StatelessWidget {
  final HomeBanner banner;

  /// Height of the status bar. The gradient runs underneath it; the text is
  /// pushed below it so the clock never sits on a headline.
  final double topInset;

  const BannerCard({super.key, required this.banner, required this.topInset});

  static const _foreground = Colors.white;

  /// The text block is anchored to the bottom of the banner rather than
  /// centred in it. Centring split the leftover height evenly and left a gap
  /// under the subtitle far bigger than it looked like it should be; pinning
  /// the block down makes that gap a fixed, small number and lets the slack
  /// collect at the top, where the status bar is already sitting in it.
  ///
  /// 30 is the floor: the CTA pill overhangs from 23 above the bottom edge,
  /// and its centred width crosses the text column.
  static const _textBottomGap = 30.0;

  /// Clearance under the status bar. Sized to the [BannerTopBar] floated over
  /// the banner, not just to the clock: the text block is bottom-anchored, but
  /// this cap is what stops a two-line headline climbing under the wordmark
  /// and the buttons.
  static const _textTopGap = BannerTopBar.reserved;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final palette = banner.palette;

    return Stack(
      fit: StackFit.expand,
      children: [
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [palette.start, palette.end],
            ),
          ),
        ),

        CustomPaint(
          painter: BannerBackdropPainter(
            backdrop: banner.backdrop,
            color: _foreground,
          ),
        ),

        // Artwork, pushed past the right edge so it bleeds like the reference
        // layout rather than sitting in a neat box. Offset below the status
        // bar so it stays optically centred in the part you can actually see.
        Positioned.fill(
          child: Padding(
            padding: EdgeInsets.only(top: topInset),
            child: Align(
              alignment: Alignment.centerRight,
              child: FractionallySizedBox(
                widthFactor: 0.36,
                heightFactor: 0.68,
                child: Transform.translate(
                  offset: const Offset(4, 0),
                  child: _BannerArt(banner: banner),
                ),
              ),
            ),
          ),
        ),

        Positioned.fill(
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              20,
              topInset + _textTopGap,
              16,
              _textBottomGap,
            ),
            // Copy is authored in the Firebase console and the banner is a
            // fixed height, so the text can never be trusted to fit: the
            // scale is capped, every string is line-limited, and both are
            // Flexible so the column shrinks instead of overflowing.
            child: MediaQuery.withClampedTextScaling(
              maxScaleFactor: 1.15,
              child: Align(
                alignment: Alignment.bottomLeft,
                child: FractionallySizedBox(
                  widthFactor: 0.62,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Flexible(
                        child: Text(
                          banner.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: textTheme.headlineSmall?.copyWith(
                            color: _foreground,
                            height: 1.18,
                          ),
                        ),
                      ),
                      if (banner.subtitle.isNotEmpty) ...[
                        // Tight to the title: the two are one unit, and the
                        // air belongs around the block, not inside it.
                        const SizedBox(height: 5),
                        Flexible(
                          child: Text(
                            banner.subtitle,
                            maxLines: 3,
                            overflow: TextOverflow.ellipsis,
                            style: textTheme.bodyMedium?.copyWith(
                              fontSize: 13,
                              color: _foreground.withValues(alpha: 0.82),
                              height: 1.42,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),

        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          height: 3,
          child: ColoredBox(color: palette.edge),
        ),
      ],
    );
  }
}

/// Resolves a banner's artwork: remote image, then bundled override, then the
/// [BannerArt] shipped with the app.
///
/// Every path falls back to the bundled SVG, so a dead URL or a mistyped asset
/// name in the console leaves a complete-looking banner rather than a hole.
class _BannerArt extends StatelessWidget {
  final HomeBanner banner;

  const _BannerArt({required this.banner});

  static bool _isSvg(String path) => path.toLowerCase().endsWith('.svg');

  @override
  Widget build(BuildContext context) {
    final bundled = SvgPicture.asset(banner.art.asset, fit: BoxFit.contain);

    final url = banner.artUrl;
    if (url != null) {
      return _isSvg(url)
          ? SvgPicture.network(
              url,
              fit: BoxFit.contain,
              placeholderBuilder: (_) => bundled,
              errorBuilder: (_, _, _) => bundled,
            )
          : Image.network(
              url,
              fit: BoxFit.contain,
              errorBuilder: (_, _, _) => bundled,
            );
    }

    final asset = banner.artAsset;
    if (asset != null) {
      return _isSvg(asset)
          ? SvgPicture.asset(
              asset,
              fit: BoxFit.contain,
              errorBuilder: (_, _, _) => bundled,
            )
          : Image.asset(
              asset,
              fit: BoxFit.contain,
              errorBuilder: (_, _, _) => bundled,
            );
    }

    return bundled;
  }
}

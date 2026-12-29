import 'package:flutter/material.dart';
import 'package:indian_constitution/shared/app_colors.dart';

/// The gradient a banner is painted with.
///
/// Banners are authored in the Firebase console, so the palette is a *named*
/// choice rather than free-form hex: whoever writes a banner picks from the
/// app's own colours and cannot land a combination that fails contrast or
/// clashes with the parchment page. Same "the enum carries its colour" idea as
/// [ArticleCategory].
enum BannerPalette {
  chakra(AppColors.chakra, AppColors.chakraDeep),
  saffron(AppColors.saffron, Color(0xFF8C3F12)),
  seal(AppColors.seal, Color(0xFF0E3F21)),
  ink(AppColors.ink, Color(0xFF0A0F16)),
  plum(Color(0xFF6B3FA0), Color(0xFF3B1F63));

  /// Top-left of the gradient.
  final Color start;

  /// Bottom-right of the gradient.
  final Color end;

  const BannerPalette(this.start, this.end);

  /// The rule along the banner's bottom edge.
  ///
  /// Derived from the banner's own colour rather than set per palette: a
  /// fixed accent (the old saffron-yellow) read as a stray line belonging to
  /// nothing once the banner behind it changed hue. Lightening [start] keeps
  /// the rule the same colour family as the banner it closes off.
  Color get edge => Color.lerp(start, Colors.white, 0.34)!;
}

/// The decorative watermark drawn behind the text.
enum BannerBackdrop { newsprint, rays, rings, none }

/// The illustration on the right of a banner.
///
/// Each value maps to a bundled SVG. Dropping a replacement file at the same
/// path re-skins a banner with no code change; [HomeBanner.artAsset] and
/// [HomeBanner.artUrl] override it entirely.
enum BannerArt {
  chakra('assets/images/banner/chakra.svg'),
  scroll('assets/images/banner/scroll.svg'),
  scales('assets/images/banner/scales.svg'),
  pillars('assets/images/banner/pillars.svg'),
  book('assets/images/banner/book.svg'),
  gavel('assets/images/banner/gavel.svg'),
  quill('assets/images/banner/quill.svg');

  final String asset;

  const BannerArt(this.asset);
}

/// One slide of the home carousel.
///
/// Content lives in the `home_banners` Firestore collection so copy and
/// artwork can change without shipping a build. Every field parses
/// defensively — a banner authored with a typo renders with a fallback
/// instead of taking the home screen down.
@immutable
class HomeBanner {
  final String id;
  final String title;
  final String subtitle;
  final String ctaLabel;

  /// In-app route the CTA opens. Null makes the banner non-tappable.
  final String? ctaRoute;

  final BannerPalette palette;
  final BannerBackdrop backdrop;
  final BannerArt art;

  /// Bundled asset (`.svg` or a raster) shown instead of [art].
  final String? artAsset;

  /// Remote image shown instead of [artAsset] and [art]. `.svg` is supported.
  final String? artUrl;

  /// Sort key, ascending.
  final int order;

  /// Set false in the console to retire a banner without deleting it.
  final bool active;

  const HomeBanner({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.ctaLabel,
    this.ctaRoute,
    this.palette = BannerPalette.chakra,
    this.backdrop = BannerBackdrop.newsprint,
    this.art = BannerArt.chakra,
    this.artAsset,
    this.artUrl,
    this.order = 0,
    this.active = true,
  });

  factory HomeBanner.fromMap(String id, Map<String, dynamic> map) {
    return HomeBanner(
      id: id,
      title: map['title'] as String? ?? '',
      subtitle: map['subtitle'] as String? ?? '',
      ctaLabel: map['ctaLabel'] as String? ?? 'Open',
      ctaRoute: _nonEmpty(map['ctaRoute']),
      palette: _byName(
        BannerPalette.values,
        map['palette'],
        BannerPalette.chakra,
      ),
      backdrop: _byName(
        BannerBackdrop.values,
        map['backdrop'],
        BannerBackdrop.newsprint,
      ),
      art: _byName(BannerArt.values, map['art'], BannerArt.chakra),
      artAsset: _nonEmpty(map['artAsset']),
      artUrl: _nonEmpty(map['artUrl']),
      // Firestore hands back numbers as num — an `as int` would throw on a
      // field someone typed as 1.0 in the console.
      order: (map['order'] as num?)?.toInt() ?? 0,
      // A banner added without the field is visible: forgetting `active` in
      // the console should not silently hide the banner you just wrote.
      active: map['active'] as bool? ?? true,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'title': title,
      'subtitle': subtitle,
      'ctaLabel': ctaLabel,
      'ctaRoute': ctaRoute,
      'palette': palette.name,
      'backdrop': backdrop.name,
      'art': art.name,
      'artAsset': artAsset,
      'artUrl': artUrl,
      'order': order,
      'active': active,
    };
  }

  /// A retired banner, or one with no title, has nothing to show — the
  /// carousel drops it rather than rendering an empty slide.
  bool get isRenderable => active && title.trim().isNotEmpty;

  /// Shown until Firestore answers, and whenever it answers with nothing —
  /// an empty collection, no network, or rules that reject the read. The
  /// carousel is therefore never blank, and the app looks finished before
  /// anyone opens the console.
  static const defaults = <HomeBanner>[
    HomeBanner(
      id: '_default_rights',
      title: 'Know Your Fundamental Rights',
      subtitle:
          'Articles 12–35, explained in plain language with the cases '
          'that shaped them.',
      ctaLabel: 'Start reading',
      palette: BannerPalette.chakra,
      backdrop: BannerBackdrop.newsprint,
      art: BannerArt.scroll,
      order: 0,
    ),
    HomeBanner(
      id: '_default_preamble',
      title: 'The Preamble, Word by Word',
      subtitle:
          'Sovereign, socialist, secular, democratic, republic — what '
          'each one actually commits us to.',
      ctaLabel: 'Read the Preamble',
      palette: BannerPalette.seal,
      backdrop: BannerBackdrop.rings,
      art: BannerArt.chakra,
      order: 1,
    ),
    HomeBanner(
      id: '_default_amendments',
      title: 'Every Amendment, In Order',
      subtitle:
          'All 107 amendments with what changed, when, and why it '
          'mattered.',
      ctaLabel: 'Browse amendments',
      palette: BannerPalette.saffron,
      backdrop: BannerBackdrop.rays,
      art: BannerArt.pillars,
      order: 2,
    ),
  ];

  static String? _nonEmpty(Object? value) {
    final text = value as String?;
    return (text == null || text.trim().isEmpty) ? null : text.trim();
  }

  /// Resolves an enum by its `name`, falling back rather than throwing.
  /// Console-authored strings are untrusted input.
  static T _byName<T extends Enum>(List<T> values, Object? name, T fallback) {
    if (name is! String) return fallback;
    for (final value in values) {
      if (value.name == name) return value;
    }
    return fallback;
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is HomeBanner &&
          other.id == id &&
          other.title == title &&
          other.subtitle == subtitle &&
          other.ctaLabel == ctaLabel &&
          other.ctaRoute == ctaRoute &&
          other.palette == palette &&
          other.backdrop == backdrop &&
          other.art == art &&
          other.artAsset == artAsset &&
          other.artUrl == artUrl &&
          other.order == order &&
          other.active == active;

  @override
  int get hashCode => Object.hash(
    id,
    title,
    subtitle,
    ctaLabel,
    ctaRoute,
    palette,
    backdrop,
    art,
    artAsset,
    artUrl,
    order,
    active,
  );
}

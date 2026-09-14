import 'package:flutter/material.dart';

/// The palette is built for *reading* — long article sessions, not dashboards.
///
/// The metaphor throughout is a printed constitutional document: warm paper,
/// ink type, hairline rules, and saffron/green used as restrained accents
/// rather than large fills.
class AppColors {
  AppColors._();

  // ── Paper: the page everything is printed on.
  /// App background. Warm rather than white — easier on the eyes over long reads.
  static const paper = Color(0xFFF6F2E9);

  /// Cards, sheets, raised surfaces. A shade lighter than [paper].
  static const surface = Color(0xFFFFFCF6);

  /// Wells and quote blocks — recessed, a shade darker than [paper].
  static const surfaceSunken = Color(0xFFEFE9DC);

  // ── Rules: hairlines and borders. Documents use rules, not drop shadows.
  static const rule = Color(0xFFDED5C4);
  static const ruleStrong = Color(0xFFC6B99F);

  // ── Ink: type, in three weights of emphasis.
  /// Body text and headings.
  static const ink = Color(0xFF17212E);

  /// Secondary copy, descriptions.
  static const inkSoft = Color(0xFF4A5566);

  /// Captions and meta — "3 min read", timestamps, labels.
  static const inkMuted = Color(0xFF8A9199);

  // ── Brand: the Ashoka Chakra blue, deepened for text-grade contrast.
  static const chakra = Color(0xFF12395C);
  static const chakraDeep = Color(0xFF0B2540);

  /// Burnt saffron — deliberately muted from the flag's bright tone so it can
  /// carry rules and accents without shouting over body text.
  static const saffron = Color(0xFFC86A28);

  /// The flag's true saffron. Badges and the tiranga rule only.
  static const saffronBright = Color(0xFFFF9933);

  static const seal = Color(0xFF1F6B3A);

  // ── Study: marker yellow for highlighted passages.
  static const highlight = Color(0xFFF2D06B);

  // ── Semantic. Warm-shifted so alerts sit on parchment instead of looking
  // like system chrome pasted onto the page.
  static const success = Color(0xFF1F6B3A);
  static const danger = Color(0xFFA8321F);
  static const warning = Color(0xFFB8860B);
  static const info = Color(0xFF12395C);
}

/// Subject areas, each with a fixed accent.
///
/// Tag colour is bound to the category here so an article tile, a detail
/// header and a filter chip cannot drift apart as those screens get built.
enum ArticleCategory {
  rights('Fundamental Rights', AppColors.seal),
  amendments('Amendments', AppColors.saffron),
  bills('Bills', AppColors.chakra),
  polity('Polity', Color(0xFF6B3FA0)),
  judiciary('Judiciary', Color(0xFF146E6B));

  final String label;
  final Color color;

  const ArticleCategory(this.label, this.color);
}

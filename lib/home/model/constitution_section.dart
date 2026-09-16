import 'package:flutter/material.dart';
import 'package:indian_constitution/shared/app_colors.dart';

/// The sections of the Constitution the home screen can show.
///
/// This list is the single source of truth for the section bar: the tabs are
/// built from [values], and the panels below them are built from [values] in
/// the same order. **Adding or removing a section is a one-line edit here and
/// nothing else** — the panel builder switches exhaustively over this enum, so
/// a new case fails to compile until it has a panel, rather than silently
/// shifting every index in the stack.
///
/// Deliberately scoped to the home feature. When the bottom nav arrives it owns
/// top-level destinations; this owns which part of the Constitution you are
/// reading inside Home. The two must not end up competing for the same places.
///
/// **Judgements is deliberately not here.** It was a tab over eight hardcoded
/// cases, which is a worse thing to ship than an absence: a reader who taps
/// "Judgements" and finds eight of them concludes the app is thin, where one
/// who never sees the tab concludes nothing at all. It returns when there is a
/// dataset behind it, alongside the bills section it belongs with — both are
/// case-and-legislation tracking rather than the text of the Constitution.
enum ConstitutionSection {
  preamble(
    'Preamble',
    'assets/images/banner/scroll.svg',
    Color(0xFF1E63C8),
    AppColors.chakra,
  ),
  articles(
    'Articles',
    'assets/images/banner/book.svg',
    Color(0xFF17914E),
    AppColors.seal,
  ),
  amendments(
    'Amendments',
    'assets/images/banner/quill.svg',
    Color(0xFFE07B1E),
    AppColors.saffron,
  ),

  /// Placed last because that is where the document puts them — after Article
  /// 395 — and the dial reads in document order.
  ///
  /// Plum rather than another blue or green: it has to stay apart from the
  /// preamble's blue and the articles' green at the low opacities the tabs wash
  /// it through, and the four existing hues had already taken the cool half of
  /// the wheel.
  schedules(
    'Schedules',
    'assets/images/banner/pillars.svg',
    Color(0xFF8E3B70),
    Color(0xFF5E2449),
  );

  /// Shown on the tab. Kept short — the bar scrolls, but long labels push the
  /// rest of the sections off-screen before the fade can hint at them.
  final String label;

  /// The mark beside the label. These are the same drawings the banners use
  /// (`BannerArt`), reused rather than duplicated: they are flat white, so the
  /// tab retints them with `BlendMode.srcIn`, which swaps the colour while
  /// leaving each drawing's internal shading intact.
  final String art;

  /// The hue the bar and sheet are washed in when this section is selected, so
  /// moving between sections changes the temperature of the page rather than
  /// just moving a highlight.
  ///
  /// Deliberately vivid. These get laid over parchment at low opacity, and a
  /// muted starting colour — the document navy and greens the rest of the app
  /// uses — turns to grey at those strengths rather than to a pastel. The
  /// muted version lives in [mark] instead.
  final Color tint;

  /// The same colour at reading strength, for the section's mark. Dark enough
  /// to stay legible against its own pale wash, where [tint] would not be.
  final Color mark;

  const ConstitutionSection(this.label, this.art, this.tint, this.mark);
}

/// The two surfaces a section paints.
///
/// The bar itself is *not* one of them — it shows the page's own
/// [AppColors.paper] straight through, so the tabs look like they are sitting
/// on the page rather than inside a band pasted across it.
///
/// That leaves two: a resting tab, coloured strongly enough to actually read as
/// its section, and the selected tab, which is near-white and shared with the
/// sheet below it.
extension SectionSurfaces on ConstitutionSection {
  /// A tab that is not selected. Laid over the page, so it sits a clear step
  /// deeper than the paper it rests on.
  Color get restingTabColor =>
      Color.alphaBlend(tint.withValues(alpha: 0.20), AppColors.paper);

  /// The selected tab *and* the sheet below it. They share a colour on
  /// purpose: that is what makes the tab read as a notch cut out of the sheet
  /// rather than a control sitting on one.
  ///
  /// Built over [AppColors.surface] rather than paper so it lands *lighter*
  /// than the bar around it — over paper it would come out the same cream as
  /// the bar and the selected tab would vanish into it.
  Color get sheetColor =>
      Color.alphaBlend(tint.withValues(alpha: 0.11), AppColors.surface);
}

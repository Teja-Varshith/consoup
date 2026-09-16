import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:indian_constitution/shared/app_colors.dart';

/// The abstract mark drawn into a tile's background.
///
/// One per section, so a Part, an amendment and a judgement are told apart at a
/// glance by their texture rather than by their colour alone. All three are
/// built from the same vocabulary — hairlines on paper — and all three are drawn
/// faint enough to read as a watermark in the card stock rather than as a
/// picture sitting on top of the words.
enum TileMotif {
  /// Concentric rings with ticks round the rim, cut off by the card's edge: the
  /// chakra, seen too close to take in whole. For the Parts of the text.
  rings,

  /// Rules stacking up from the bottom corner, each one longer than the last —
  /// a text written over, and over. For amendments.
  strata,

  /// Columns under an architrave. Drawn for judgements, which are not a section
  /// at present — kept because that is the one they will come back with, and a
  /// motif is cheaper to leave than to redraw.
  colonnade,

  /// Ruled rows crossed by a column rule — a page of a register. For the
  /// Schedules, which are lists and tables rather than prose: the States and
  /// their territories, the three Lists, the twenty-two languages.
  ledger,
}

/// One row in a section's list: a numbered thing with a name and a span.
///
/// Shared by all three list sections on purpose — a Part, an amendment and a
/// judgement are the same shape of object to a reader (a number, what it is,
/// and what it covers), so they get the same tile and differ only in [accent]
/// and [motif]. Anything that needs a genuinely different layout does not
/// belong in this widget.
class SectionTile extends StatelessWidget {
  /// The number the thing is known by: a Part's roman numeral, an amendment's
  /// number, a judgement's year. Scaled down to fit rather than wrapped, so
  /// every badge in a list is the same size and the titles beside them line up.
  final String badge;

  /// What it is — the Part's name, what the amendment changed, the case name.
  final String title;

  /// What it covers — the articles in the Part, the amendment's year, the court.
  final String subtitle;

  /// Drawn at low opacity throughout: the badge, the motif and the wash behind
  /// it are all this one colour. Pass the section's own hue and the list reads
  /// as belonging to the section that opened it.
  final Color accent;

  final TileMotif motif;

  /// Standing in for the chevron when a row is not something you can open — a
  /// repealed Part, say. Set it and [onTap] is ignored.
  final String? flag;

  /// How much of what this row holds has been read, 0 to 1.
  ///
  /// Drawn as a rule along the very bottom edge of the card, which costs the
  /// row no height and is legible at a glance down a list of twenty-six. Null
  /// for rows where the idea does not apply — an amendment is not something you
  /// are part way through.
  final double? progress;

  final VoidCallback? onTap;

  /// Shown under the subtitle — the Read and Saved badges, where a row has
  /// either. Null for nothing.
  final Widget? footer;

  const SectionTile({
    super.key,
    required this.badge,
    required this.title,
    required this.subtitle,
    required this.accent,
    required this.motif,
    this.flag,
    this.progress,
    this.onTap,
    this.footer,
  });

  /// Fixed, so the titles line up down the list however long the numeral is.
  static const _badgeWidth = 50.0;
  static const _badgeHeight = 46.0;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    /// Flagged rows are dead ends and look it. A row with no [onTap] yet is not
    /// — it is a row whose destination has not been built, so it reads normally
    /// and simply offers no chevron to press.
    final isSpent = flag != null;
    final isOpen = !isSpent && onTap != null;

    return Material(
      color: AppColors.surface,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: AppColors.rule),
      ),
      child: InkWell(
        onTap: isOpen ? onTap : null,
        child: Stack(
          children: [
            // Behind everything, including the ink splash.
            Positioned.fill(
              child: CustomPaint(
                painter: _MotifPainter(motif: motif, accent: accent),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(13, 12, 12, 12),
              child: Row(
                children: [
                  _Badge(text: badge, accent: accent, muted: isSpent),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          title,
                          style: textTheme.titleMedium?.copyWith(
                            fontSize: 16,
                            height: 1.25,
                            color: isSpent ? AppColors.inkSoft : AppColors.ink,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 5),
                        Text(
                          subtitle,
                          style: textTheme.labelSmall?.copyWith(
                            fontSize: 11.5,
                            letterSpacing: 0.3,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        if (footer case final footer?) ...[
                          const SizedBox(height: 8),
                          footer,
                        ],
                      ],
                    ),
                  ),
                  if (isSpent) ...[
                    const SizedBox(width: 10),
                    _Flag(flag!),
                  ] else if (isOpen) ...[
                    const SizedBox(width: 10),
                    Icon(
                      Icons.chevron_right_rounded,
                      size: 21,
                      color: AppColors.inkMuted.withValues(alpha: 0.9),
                    ),
                  ],
                ],
              ),
            ),
            if (progress != null && progress! > 0)
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: _Bar(fraction: progress!, accent: accent),
              ),
          ],
        ),
      ),
    );
  }
}

/// How far through, as a rule along the foot of the card.
class _Bar extends StatelessWidget {
  final double fraction;
  final Color accent;

  const _Bar({required this.fraction, required this.accent});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 3,
      // The unread remainder is left as the card's own surface rather than
      // given a track of its own: a full-width rule under every row would read
      // as a border, and this has to say "part way" at a glance.
      child: Align(
        alignment: Alignment.centerLeft,
        child: FractionallySizedBox(
          widthFactor: fraction.clamp(0.0, 1.0),
          heightFactor: 1,
          child: ColoredBox(color: accent.withValues(alpha: 0.75)),
        ),
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  final String text;
  final Color accent;
  final bool muted;

  const _Badge({required this.text, required this.accent, this.muted = false});

  @override
  Widget build(BuildContext context) {
    final colour = muted ? AppColors.inkMuted : accent;

    return Container(
      width: SectionTile._badgeWidth,
      height: SectionTile._badgeHeight,
      padding: const EdgeInsets.symmetric(horizontal: 6),
      decoration: BoxDecoration(
        color: colour.withValues(alpha: 0.09),
        borderRadius: BorderRadius.circular(11),
        border: Border.all(color: colour.withValues(alpha: 0.24)),
      ),
      child: Center(
        // Long numerals — XVIII, XXII — shrink rather than wrap or clip.
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            text,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              fontSize: 17,
              height: 1,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.4,
              color: colour,
            ),
          ),
        ),
      ),
    );
  }
}

/// Why a row cannot be opened, said in one word.
class _Flag extends StatelessWidget {
  final String text;

  const _Flag(this.text);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.surfaceSunken,
        borderRadius: BorderRadius.circular(100),
        border: Border.all(color: AppColors.rule),
      ),
      child: Text(
        text,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(fontSize: 10.5),
      ),
    );
  }
}

/// The watermark: a wash in from the right edge, and one motif drawn over it.
///
/// Everything is anchored to the right-hand edge and allowed to run off it. A
/// pattern that fits inside the card reads as a picture placed there; one that
/// is plainly a detail of something larger reads as texture, and leaves the left
/// of the card — where the words are — clear.
class _MotifPainter extends CustomPainter {
  final TileMotif motif;
  final Color accent;

  const _MotifPainter({required this.motif, required this.accent});

  /// Faint on purpose. Much past this and the hairlines start competing with
  /// the subtitle for attention.
  static const _lineAlpha = 0.13;
  static const _washAlpha = 0.055;

  @override
  void paint(Canvas canvas, Size size) {
    final bounds = Offset.zero & size;

    canvas.drawRect(
      bounds,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.centerRight,
          end: Alignment.centerLeft,
          colors: [
            accent.withValues(alpha: _washAlpha),
            accent.withValues(alpha: 0),
          ],
        ).createShader(bounds),
    );

    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..strokeCap = StrokeCap.round
      ..color = accent.withValues(alpha: _lineAlpha);

    switch (motif) {
      case TileMotif.rings:
        _rings(canvas, size, line);
      case TileMotif.strata:
        _strata(canvas, size, line);
      case TileMotif.colonnade:
        _colonnade(canvas, size, line);
      case TileMotif.ledger:
        _ledger(canvas, size, line);
    }
  }

  /// Evenly ruled rows with one column rule down them, running off the right
  /// edge — a register page seen at its corner.
  ///
  /// Even spacing is the point, and what tells it apart from [_strata]: the
  /// strata stack up unevenly because an amended text accretes, whereas a
  /// Schedule is a table that was ruled before anything was written in it.
  void _ledger(Canvas canvas, Size size, Paint line) {
    const inset = 8.0;
    const rows = 6;
    final step = (size.height - inset * 2) / rows;

    for (var i = 0; i <= rows; i++) {
      final y = inset + i * step;
      canvas.drawLine(
        Offset(size.width - 96, y),
        Offset(size.width - 6, y),
        line,
      );
    }

    canvas.drawLine(
      Offset(size.width - 34, inset),
      Offset(size.width - 34, size.height - inset),
      line,
    );
  }

  /// Centred just off the right edge, so the rings are read as arcs.
  void _rings(Canvas canvas, Size size, Paint line) {
    final centre = Offset(size.width - 16, size.height / 2);

    for (var i = 0; i < 6; i++) {
      canvas.drawCircle(centre, 15 + i * 14, line);
    }

    // Ticks round the outermost band only — the chakra's spokes, at the one
    // radius where they do not crowd the rings.
    for (var i = 0; i < 12; i++) {
      final angle = i * math.pi / 6;
      final direction = Offset(math.cos(angle), math.sin(angle));
      canvas.drawLine(centre + direction * 71, centre + direction * 85, line);
    }
  }

  /// A staircase of rules out of the bottom corner, longest at the bottom.
  void _strata(Canvas canvas, Size size, Paint line) {
    for (var i = 0; i < 7; i++) {
      final y = size.height - 7 - i * 7.5;
      if (y < 4) break;
      final x = size.width - 34 - i * 15;
      canvas.drawLine(Offset(x, y), Offset(size.width - 6, y), line);
    }
  }

  /// Columns under an architrave, cut off at the card's edge.
  void _colonnade(Canvas canvas, Size size, Paint line) {
    const heights = [0.60, 0.74, 0.86, 0.86, 0.74, 0.60];
    final base = size.height - 5;
    var tallest = base;

    for (var i = 0; i < heights.length; i++) {
      final x = size.width - 12 - i * 13;
      final top = base - size.height * heights[i];
      if (top < tallest) tallest = top;
      canvas.drawLine(Offset(x, top), Offset(x, base), line);
    }

    final architrave = tallest - 5;
    canvas.drawLine(
      Offset(size.width - 12 - (heights.length - 1) * 13, architrave),
      Offset(size.width - 6, architrave),
      line,
    );
  }

  @override
  bool shouldRepaint(_MotifPainter oldDelegate) =>
      oldDelegate.motif != motif || oldDelegate.accent != accent;
}

import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:indian_constitution/articles/model/article.dart';
import 'package:indian_constitution/articles/model/constitution_part.dart';
import 'package:indian_constitution/providers.dart';
import 'package:indian_constitution/routes.dart';
import 'package:indian_constitution/shared/app_colors.dart';
import 'package:indian_constitution/shared/app_theme.dart';

/// The articles inside one Part.
///
/// A route of its own, unlike the four home sections, so it may have a
/// [Scaffold] and a scroll view of its own — and needs both: Part V runs to a
/// hundred articles.
///
/// Opens on a plate the height of the home banner, carrying the Part's name over
/// a dark ground, and collapses to a plain bar as the articles come up past it.
/// The plate is [_Backdrop], which paints a chakra for now and is the one place
/// to hang artwork per Part when there is any.
class PartArticlesScreen extends ConsumerWidget {
  /// Null when the path names a Part that does not exist — a hand-typed or a
  /// stale link. Handled here rather than by the router so the back button
  /// still behaves.
  final ConstitutionPart? part;

  const PartArticlesScreen({super.key, required this.part});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final part = this.part;
    if (part == null) return const _UnknownPart();

    final articles = ref.watch(partArticlesProvider(part.numeral));

    return Scaffold(
      backgroundColor: AppColors.paper,
      bottomNavigationBar: _PartStepper(current: part),
      body: CustomScrollView(
        slivers: [
          _PartPlate(part: part),
          articles.when(
            data: (list) => _ArticleList(part: part, articles: list),
            loading: () => const _Filler(child: CircularProgressIndicator()),
            error: (error, _) => _Filler(
              child: Text(
                'The text could not be read.',
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// The collapsing plate at the top.
class _PartPlate extends StatelessWidget {
  final ConstitutionPart part;

  const _PartPlate({required this.part});

  /// Deeper than [AppColors.seal], which is a reading colour and too light to
  /// carry white type across a whole plate.
  static const _ground = Color(0xFF103A21);

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    // Just short of the home banner, which is `width * 0.58` clamped to
    // 196–230. Near enough to rhyme with it, not so near it reads as a copy.
    final height = (width * 0.55).clamp(186.0, 218.0);

    return SliverAppBar(
      pinned: true,
      // Excludes the status bar — Flutter adds that on top of this itself.
      expandedHeight: height,
      backgroundColor: _ground,
      foregroundColor: AppColors.surface,
      elevation: 0,
      scrolledUnderElevation: 0,
      // The theme hangs a parchment hairline under every app bar, which over a
      // dark plate reads as a stray pale line. Nothing, here.
      shape: const Border(),
      // White status-bar icons for as long as this dark plate is under them.
      systemOverlayStyle: SystemUiOverlayStyle.light,
      // The number rides in the toolbar row — beside the back arrow at the top
      // of the open plate, and all that is left once it shuts. The *name* is
      // not up here on purpose: a FlexibleSpaceBar title has to shrink into a
      // 56-pixel toolbar, which is one line, and half of "Special Provisions
      // relating to Certain Classes" names nothing. It goes in the plate below
      // instead, where there is room to set it whole.
      title: Text(
        'Part ${part.numeral}',
        style: Theme.of(context).textTheme.titleMedium?.copyWith(
          fontSize: 16,
          color: AppColors.surface,
        ),
      ),
      flexibleSpace: FlexibleSpaceBar(background: _Backdrop(part: part)),
    );
  }
}

/// What sits behind the Part's name.
///
/// A chakra drawn large and cut off by the plate's edges, over a ground that
/// deepens as it falls. Artwork for a Part — an image of the Panchayat, of a
/// court — goes here when there is any: drop an [Image] in under the scrim and
/// the type above it keeps working, which is what the scrim is for.
class _Backdrop extends StatelessWidget {
  final ConstitutionPart part;

  const _Backdrop({required this.part});

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF164A28), Color(0xFF0C2A17)],
            ),
          ),
        ),
        CustomPaint(painter: const _ChakraPlatePainter()),
        // Darkens only where the type is, so the drawing keeps its top half.
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.bottomCenter,
              end: Alignment.center,
              colors: [Color(0x8C000000), Color(0x00000000)],
            ),
          ),
        ),
        // Anchored to the foot of the plate and left to grow upward, so a long
        // name takes the lines it needs instead of being cut to fit. Every
        // Part's name runs to two lines at most at this size, and there is the
        // better part of a banner's height above it either way.
        Positioned(
          left: 20,
          right: 20,
          bottom: 18,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                part.articleLabel.toUpperCase(),
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.5,
                  color: AppColors.surface.withValues(alpha: 0.7),
                ),
              ),
              const SizedBox(height: 9),
              Text(
                part.name,
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontSize: 22,
                  height: 1.2,
                  color: AppColors.surface,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// The chakra, drawn far too large to fit and let run off two edges — so it
/// reads as a detail of something rather than a logo dropped in the corner.
class _ChakraPlatePainter extends CustomPainter {
  const _ChakraPlatePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final centre = Offset(size.width * 0.84, size.height * 0.34);
    final radius = size.height * 0.62;

    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.1
      ..strokeCap = StrokeCap.round
      ..color = AppColors.surface.withValues(alpha: 0.11);

    canvas.drawCircle(centre, radius, line);
    canvas.drawCircle(centre, radius * 0.72, line);
    canvas.drawCircle(centre, radius * 0.2, line);

    // The 24 spokes, kept to the band between the inner and outer rings where
    // they read as spokes rather than as a starburst.
    for (var i = 0; i < 24; i++) {
      final angle = i * math.pi / 12;
      final direction = Offset(math.cos(angle), math.sin(angle));
      canvas.drawLine(
        centre + direction * (radius * 0.2),
        centre + direction * (radius * 0.72),
        line,
      );
    }
  }

  @override
  bool shouldRepaint(_ChakraPlatePainter oldDelegate) => false;
}

/// The articles, under a count of them.
class _ArticleList extends StatelessWidget {
  final ConstitutionPart part;
  final List<Article> articles;

  const _ArticleList({required this.part, required this.articles});

  @override
  Widget build(BuildContext context) {
    final reading = Theme.of(context).reading;

    if (articles.isEmpty) {
      return _Filler(
        child: Text(
          'The text of this Part is not in the bundled copy.',
          style: reading.articleLead,
          textAlign: TextAlign.center,
        ),
      );
    }

    return SliverList.list(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 22, 20, 14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                '${articles.length} Articles',
                style: reading.articleTitle.copyWith(fontSize: 19),
              ),
              const Spacer(),
              Text(part.range, style: reading.meta),
            ],
          ),
        ),
        for (final article in articles)
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 9),
            child: _ArticleTile(article),
          ),
        const SizedBox(height: 28),
      ],
    );
  }
}

class _ArticleTile extends ConsumerWidget {
  final Article article;

  const _ArticleTile(this.article);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textTheme = Theme.of(context).textTheme;
    final progress = ref.watch(articleProgressProvider);
    final read = progress.isRead(article.number);
    final saved = progress.isBookmarked(article.number);

    return Material(
      color: AppColors.surface,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: AppColors.rule),
      ),
      child: InkWell(
        onTap: () => context.push(AppRoute.articlePath(article.number)),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 11, 14, 12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _number(context),
              const SizedBox(width: 13),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Uncapped, however many lines that takes. A marginal
                        // heading is the whole of what an article is called —
                        // some run to thirty words — and half of one is no use
                        // for telling it from the article above it.
                        Expanded(
                          child: Text(
                            article.title,
                            style: textTheme.titleMedium?.copyWith(
                              fontSize: 15.5,
                              height: 1.28,
                            ),
                          ),
                        ),
                        // Alongside the name, not under the card: these say
                        // something about *this* article, so they belong on the
                        // line that names it. Held to the first line however
                        // far the heading runs.
                        if (read || saved) ...[
                          const SizedBox(width: 10),
                          Padding(
                            padding: const EdgeInsets.only(top: 1),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                if (read) const _ReadChip(),
                                if (read && saved) const SizedBox(width: 8),
                                if (saved)
                                  const Icon(
                                    Iconsax.bookmark,
                                    size: 15,
                                    color: AppColors.chakra,
                                  ),
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),
                    if (article.text.isNotEmpty) ...[
                      const SizedBox(height: 5),
                      Text(
                        article.text,
                        style: textTheme.bodySmall?.copyWith(
                          fontSize: 12.5,
                          height: 1.45,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Fixed width, so every title down the list starts in the same column —
  /// '243ZG' shrinks to fit rather than pushing the column across.
  Widget _number(BuildContext context) {
    return Container(
      width: 48,
      height: 40,
      padding: const EdgeInsets.symmetric(horizontal: 5),
      decoration: BoxDecoration(
        color: AppColors.seal.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(9),
        border: Border.all(color: AppColors.seal.withValues(alpha: 0.2)),
      ),
      child: Center(
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            article.number,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              fontSize: 15,
              height: 1,
              fontWeight: FontWeight.w700,
              color: AppColors.seal,
            ),
          ),
        ),
      ),
    );
  }
}

/// That this one has been read.
///
/// Deliberately colourless — a hairline, a tick and the word, in the same muted
/// ink as everything else that is not the text. It is a note in the margin, not
/// an award: colouring and filling it made every finished article shout down the
/// article next to it.
class _ReadChip extends StatelessWidget {
  const _ReadChip();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(7, 3, 9, 3),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(100),
        border: Border.all(color: AppColors.rule),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.check_rounded, size: 12, color: AppColors.inkSoft),
          const SizedBox(width: 4),
          Text(
            'Read',
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
              fontSize: 10.5,
              height: 1,
              fontWeight: FontWeight.w600,
              color: AppColors.inkSoft,
            ),
          ),
        ],
      ),
    );
  }
}

/// Moves to the Part either side of this one, and names the one you are in.
///
/// The Parts are a sequence and are read as one, so the way on should not be a
/// trip back to the list every time. Repealed Parts are stepped over — there is
/// nothing in them to arrive at.
class _PartStepper extends StatelessWidget {
  final ConstitutionPart current;

  const _PartStepper({required this.current});

  ConstitutionPart? _step(int direction) {
    final parts = ConstitutionPart.all;
    var index = parts.indexOf(current) + direction;

    while (index >= 0 && index < parts.length) {
      if (!parts[index].repealed) return parts[index];
      index += direction;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final previous = _step(-1);
    final next = _step(1);

    return Material(
      color: AppColors.surface,
      shape: const Border(top: BorderSide(color: AppColors.rule)),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 52,
          child: Row(
            children: [
              _arrow(context, Icons.chevron_left_rounded, previous),
              Expanded(
                child: Center(
                  child: Text(
                    'Part ${current.numeral} · ${current.name}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      fontSize: 13,
                      color: AppColors.inkSoft,
                    ),
                  ),
                ),
              ),
              _arrow(context, Icons.chevron_right_rounded, next),
            ],
          ),
        ),
      ),
    );
  }

  Widget _arrow(BuildContext context, IconData icon, ConstitutionPart? to) {
    return SizedBox(
      width: 52,
      child: IconButton(
        // Replaced, not pushed: stepping through twenty-six Parts should not
        // leave twenty-six of them stacked under the back button.
        onPressed: to == null
            ? null
            : () => context.pushReplacement(AppRoute.partPath(to.numeral)),
        icon: Icon(icon),
        iconSize: 26,
        color: AppColors.chakra,
        disabledColor: AppColors.inkMuted.withValues(alpha: 0.35),
        tooltip: to == null ? null : 'Part ${to.numeral}',
      ),
    );
  }
}

/// A sliver holding one thing in the middle of what is left of the screen.
class _Filler extends StatelessWidget {
  final Widget child;

  const _Filler({required this.child});

  @override
  Widget build(BuildContext context) {
    return SliverToBoxAdapter(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(32, 70, 32, 70),
        child: Center(child: child),
      ),
    );
  }
}

class _UnknownPart extends StatelessWidget {
  const _UnknownPart();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Not found')),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Text(
            'There is no such Part of the Constitution.',
            style: Theme.of(context).reading.articleLead,
            textAlign: TextAlign.center,
          ),
        ),
      ),
    );
  }
}

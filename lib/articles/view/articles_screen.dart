import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:indian_constitution/articles/model/article_progress.dart';
import 'package:indian_constitution/articles/model/constitution_part.dart';
import 'package:indian_constitution/providers.dart';
import 'package:indian_constitution/routes.dart';
import 'package:indian_constitution/shared/app_colors.dart';
import 'package:indian_constitution/shared/app_theme.dart';
import 'package:indian_constitution/shared/section_tile.dart';

/// The Parts of the Constitution, as the way into its articles.
///
/// A panel rather than a route: `SectionPanels` keeps all four sections alive
/// inside one `IndexedStack` under the home scroll view, and that hands its
/// children unbounded height. So this has to be intrinsically sized — a
/// [Column], or a list built with `shrinkWrap: true` and
/// `physics: NeverScrollableScrollPhysics()`. Give it a scrollable of its own
/// and the unbounded height it inherits will throw.
///
/// Nobody reads 395 articles as one list, so the Parts are the index: each tile
/// opens the articles inside that Part. The division comes from
/// [ConstitutionPart.all].
class ArticlesScreen extends ConsumerWidget {
  const ArticlesScreen({super.key});

  /// The Articles section's own hue, the one the dial shows its name in.
  static const _accent = AppColors.seal;

  /// The span of articles, and how far into them the reader has got — but only
  /// once they have started. An untouched Part says what it holds and leaves it
  /// at that; "0 read" on twenty-six rows is a wall of nothing.
  static String _subtitle(ConstitutionPart part, PartProgress? progress) {
    if (progress == null || !progress.isStarted) return part.articleLabel;
    if (progress.isFinished) return '${part.articleLabel} · all read';
    return '${part.articleLabel} · ${progress.read} read';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final reading = Theme.of(context).reading;
    final parts = ConstitutionPart.all;
    final progress = ref.watch(partProgressProvider);

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Read by Part', style: reading.articleTitle),
          const SizedBox(height: 9),
          Container(
            height: 2,
            width: 34,
            color: _accent.withValues(alpha: 0.45),
          ),
          const SizedBox(height: 14),
          Text(
            'All 395 articles, in the ${parts.length} Parts the Constitution '
            'divides them into. Open a Part to read the articles inside it.',
            style: reading.articleLead.copyWith(fontSize: 16),
          ),
          const SizedBox(height: 18),
          const _Overall(accent: _accent),
          const SizedBox(height: 20),

          for (final part in parts)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: SectionTile(
                badge: part.numeral,
                title: part.name,
                subtitle: _subtitle(part, progress[part.numeral]),
                accent: _accent,
                motif: TileMotif.rings,
                flag: part.repealed ? 'Repealed' : null,
                progress: progress[part.numeral]?.fraction,
                onTap: () => context.push(AppRoute.partPath(part.numeral)),
              ),
            ),
        ],
      ),
    );
  }
}

/// How far through the whole text the reader is, and how much they have kept.
///
/// Sits above the Parts rather than inside one, because it is the only place
/// that can say it: no single Part knows what the rest of them add up to.
class _Overall extends ConsumerWidget {
  final Color accent;

  const _Overall({required this.accent});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final overall = ref.watch(overallProgressProvider);
    final saved = ref.watch(
      articleProgressProvider.select((it) => it.bookmarked.length),
    );

    // Nothing to report before the text has loaded, and nothing worth a panel
    // before anything has been read or kept.
    if (overall.total == 0 || (!overall.isStarted && saved == 0)) {
      return const SizedBox.shrink();
    }

    final textTheme = Theme.of(context).textTheme;

    return Container(
      padding: const EdgeInsets.fromLTRB(15, 13, 15, 14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: AppColors.rule),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                '${overall.read} of ${overall.total} read',
                style: textTheme.titleMedium?.copyWith(fontSize: 15),
              ),
              const Spacer(),
              if (saved > 0)
                Text(
                  '$saved saved',
                  style: textTheme.labelSmall?.copyWith(fontSize: 11.5),
                ),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(3),
            child: LinearProgressIndicator(
              value: overall.fraction,
              minHeight: 5,
              backgroundColor: AppColors.surfaceSunken,
              color: accent,
            ),
          ),
        ],
      ),
    );
  }
}

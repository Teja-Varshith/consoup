import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:indian_constitution/articles/model/article.dart';
import 'package:indian_constitution/articles/model/constitution_part.dart';
import 'package:indian_constitution/library/model/library_ref.dart';
import 'package:indian_constitution/providers.dart';
import 'package:indian_constitution/routes.dart';
import 'package:indian_constitution/shared/app_colors.dart';
import 'package:indian_constitution/shared/section_tile.dart';
import 'package:indian_constitution/shared/status_badges.dart';
import 'package:indian_constitution/shared/step_bar.dart';
import 'package:indian_constitution/shared/app_theme.dart';

/// The articles inside one Part.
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
          const SliverAppBar(pinned: true, shape: Border()),
          SliverToBoxAdapter(
            child: _PartHeading(part: part, count: articles.value?.length),
          ),
          articles.when(
            data: (list) => _ArticleList(articles: list),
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

class _PartHeading extends StatelessWidget {
  final ConstitutionPart part;

  /// Null while the text is being read.
  final int? count;

  const _PartHeading({required this.part, required this.count});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 4, 24, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            part.numeral,
            style: theme.textTheme.displayLarge?.copyWith(
              fontSize: 60,
              height: 1.05,
              letterSpacing: -1,
              color: AppColors.seal,
            ),
          ),
          const SizedBox(height: 6),
          Text(part.name, style: theme.textTheme.headlineMedium),
          ListHeading(switch (count) {
            null => 'Articles',
            1 => '1 article',
            final n => '$n articles',
          }, trailing: Text(part.range, style: theme.reading.meta)),
        ],
      ),
    );
  }
}

class _ArticleList extends ConsumerWidget {
  final List<Article> articles;

  const _ArticleList({required this.articles});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final progress = ref.watch(articleProgressProvider);
    return SliverPadding(
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 36),
      sliver: SliverList.builder(
        itemCount: articles.length,
        itemBuilder: (context, i) {
          final article = articles[i];
          return SectionTile(
            badge: article.number,
            title: article.title,
            titleLines: 6,
            accent: AppColors.seal,
            flag: article.repealed ? 'Omitted' : null,
            onTap: () => context.push(AppRoute.articlePath(article.number)),
            footer: StatusBadges.forItem(
              progress,
              LibraryRef.article(article.number),
            ),
          );
        },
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

    return StepBar(
      previous: previous == null
          ? null
          : StepTarget(
              path: AppRoute.partPath(previous.numeral),
              label: 'Part ${previous.numeral}',
            ),
      next: next == null
          ? null
          : StepTarget(
              path: AppRoute.partPath(next.numeral),
              label: 'Part ${next.numeral}',
            ),
      center: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4),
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

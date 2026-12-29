import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:indian_constitution/amendments/model/amendment.dart';
import 'package:indian_constitution/articles/model/article.dart';
import 'package:indian_constitution/library/model/library_ref.dart';
import 'package:indian_constitution/providers.dart';
import 'package:indian_constitution/routes.dart';
import 'package:indian_constitution/shared/app_colors.dart';
import 'package:indian_constitution/shared/app_theme.dart';
import 'package:indian_constitution/shared/section_tile.dart';
import 'package:indian_constitution/shared/step_bar.dart';

/// One amendment: what it did, article by article.
class AmendmentScreen extends ConsumerWidget {
  final int number;

  const AmendmentScreen({super.key, required this.number});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final all = ref.watch(amendmentsProvider).value ?? const <Amendment>[];
    final index = all.indexWhere((a) => a.number == number);
    final amendment = index < 0 ? null : all[index];

    final item = LibraryRef.amendment(number);
    final progress = ref.watch(articleProgressProvider);
    final controller = ref.read(articleProgressControllerProvider);

    StepTarget? step(int at) => at < 0 || at >= all.length
        ? null
        : StepTarget(
            path: AppRoute.amendmentPath(all[at].number),
            label: '${all[at].ordinal} Amendment',
          );

    return Scaffold(
      appBar: AppBar(
        shape: const Border(),
        title: Text(
          amendment == null ? 'Amendment' : '${amendment.ordinal} Amendment',
        ),
        actions: [
          if (amendment != null)
            IconButton(
              onPressed: () => controller.toggleBookmarkOf(item),
              icon: Icon(
                progress.isBookmarked(item.key)
                    ? Iconsax.bookmark
                    : Iconsax.bookmark_copy,
              ),
              color: progress.isBookmarked(item.key) ? AppColors.chakra : null,
              tooltip: progress.isBookmarked(item.key)
                  ? 'Remove bookmark'
                  : 'Bookmark',
            ),
        ],
      ),
      body: switch (amendment) {
        final found? => _Body(amendment: found),
        // Not "no such amendment" while the list is still being read.
        _ when ref.watch(amendmentsProvider).isLoading => const SizedBox(),
        _ => const _Missing(),
      },
      bottomNavigationBar: amendment == null
          ? null
          : StepBar(
              previous: step(index - 1),
              next: step(index + 1),
              center: ReadToggle(
                read: progress.isRead(item.key),
                onPressed: () => controller.toggleReadOf(item),
              ),
            ),
    );
  }
}

class _Body extends ConsumerWidget {
  final Amendment amendment;

  const _Body({required this.amendment});

  static const _verbs = {
    'inserted': 'Added',
    'substituted': 'Rewritten',
    'omitted': 'Removed',
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final reading = theme.reading;
    final articles = {
      for (final a in ref.watch(articlesProvider).value ?? const <Article>[])
        a.number: a.title,
    };
    // One row an article, however many things were done to it.
    final actions = <String, Set<String>>{};
    for (final c in amendment.changes) {
      actions
          .putIfAbsent(c.article, () => {})
          .add(_verbs[c.action] ?? 'Changed');
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(24, 4, 24, 48),
      children: [
        Text(
          '${amendment.year}',
          style: theme.textTheme.displayLarge?.copyWith(
            fontSize: 60,
            height: 1.05,
            letterSpacing: -2,
            color: AppColors.saffron,
          ),
        ),
        const SizedBox(height: 6),
        Text(amendment.title, style: theme.textTheme.headlineMedium),
        const SizedBox(height: 14),
        Text(amendment.gist, style: reading.articleBody),
        const SizedBox(height: 14),
        Text(
          [amendment.name, ?amendment.commencement].join('\n'),
          style: reading.meta.copyWith(height: 1.6),
        ),
        if (actions.isNotEmpty) ...[
          const ListHeading('What it changed'),
          for (final MapEntry(key: number, value: done) in actions.entries)
            SectionTile(
              badge: number,
              title: articles[number] ?? 'Article $number',
              subtitle: done.join(', '),
              accent: AppColors.seal,
              onTap: () => context.push(AppRoute.articlePath(number)),
            ),
          const SizedBox(height: 16),
          Text(
            'From the notes in the official text. Where a whole Part was '
            'replaced, not every article in it is listed.',
            style: reading.meta.copyWith(height: 1.5),
          ),
        ],
      ],
    );
  }
}

class _Missing extends StatelessWidget {
  const _Missing();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Text(
          'There is no amendment by that number in this copy of the text.',
          textAlign: TextAlign.center,
          style: Theme.of(
            context,
          ).textTheme.bodyMedium?.copyWith(color: AppColors.inkMuted),
        ),
      ),
    );
  }
}

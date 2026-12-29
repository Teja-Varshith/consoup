import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:indian_constitution/articles/model/article.dart';
import 'package:indian_constitution/library/model/library_ref.dart';
import 'package:indian_constitution/providers.dart';
import 'package:indian_constitution/reading/reading_scale.dart';
import 'package:indian_constitution/routes.dart';
import 'package:indian_constitution/schedules/model/schedule.dart';
import 'package:indian_constitution/shared/app_colors.dart';
import 'package:indian_constitution/shared/app_theme.dart';
import 'package:indian_constitution/shared/section_tile.dart';
import 'package:indian_constitution/shared/step_bar.dart';

/// One Schedule, read end to end.
///
/// A route rather than a panel, because a Schedule is long — the Ninth runs to
/// two hundred and eighty-one Acts — and because it is somewhere you arrive
/// from an article as often as from the list.
class ScheduleScreen extends ConsumerWidget {
  final int number;

  const ScheduleScreen({super.key, required this.number});

  static const _accent = Color(0xFF5E2449);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final schedule = ref
        .watch(schedulesProvider)
        .value
        ?.where((s) => s.number == number)
        .firstOrNull;

    final item = LibraryRef.schedule(number);
    final progress = ref.watch(articleProgressProvider);
    final controller = ref.read(articleProgressControllerProvider);

    StepTarget? step(int to) => to < 1 || to > 12
        ? null
        : StepTarget(path: AppRoute.schedulePath(to), label: 'Schedule $to');

    return Scaffold(
      appBar: AppBar(
        title: Text(schedule?.name ?? 'Schedule'),
        shape: const Border(),
        actions: [
          const TextSizeButton(),
          if (schedule != null)
            _BookmarkButton(
              saved: progress.isBookmarked(item.key),
              onPressed: () => controller.toggleBookmarkOf(item),
            ),
        ],
      ),
      body: switch (schedule) {
        final found? => _Body(schedule: found, accent: _accent),
        _ when ref.watch(schedulesProvider).isLoading => const SizedBox(),
        _ => const _Missing(),
      },
      bottomNavigationBar: schedule == null
          ? null
          : StepBar(
              previous: step(number - 1),
              next: step(number + 1),
              center: ReadToggle(
                read: progress.isRead(item.key),
                onPressed: () => controller.toggleReadOf(item),
              ),
            ),
    );
  }
}

class _Body extends ConsumerWidget {
  final Schedule schedule;
  final Color accent;

  const _Body({required this.schedule, required this.accent});

  static final _numbered = RegExp(
    r'^(\d+[A-Z]{0,2}|[IVXLC]+)\.\s+(.*)$',
    dotAll: true,
  );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final titles = {
      for (final a in ref.watch(articlesProvider).value ?? const <Article>[])
        a.number: a.title,
    };
    // The heading, then one item per entry: the Ninth has hundreds, so they
    // are built as they scroll into view.
    final rows = <Object>[
      for (final section in schedule.sections) ...[
        if (section.heading.isNotEmpty) section,
        ...section.entries,
      ],
    ];

    return SelectionArea(
      child: CustomScrollView(
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(24, 4, 24, 18),
            sliver: SliverList.list(
              children: [
                Text(
                  '${schedule.number}',
                  style: theme.textTheme.displayLarge?.copyWith(
                    fontSize: 60,
                    height: 1.05,
                    letterSpacing: -2,
                    color: accent,
                  ),
                ),
                const SizedBox(height: 6),
                Text(schedule.title, style: theme.textTheme.headlineMedium),
              ],
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            sliver: SliverList.builder(
              itemCount: rows.length,
              itemBuilder: (_, i) => switch (rows[i]) {
                ScheduleSection(:final heading) => Padding(
                  padding: const EdgeInsets.only(bottom: 14),
                  child: ListHeading(heading),
                ),
                final entry => Scaled(child: _Entry('$entry')),
              },
            ),
          ),
          if (schedule.articles.isNotEmpty)
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 0),
              sliver: SliverList.list(
                children: [
                  const ListHeading('Articles that rely on it'),
                  for (final number in schedule.articles)
                    SectionTile(
                      badge: number,
                      title: titles[number] ?? 'Article $number',
                      accent: AppColors.seal,
                      onTap: () => context.push(AppRoute.articlePath(number)),
                    ),
                ],
              ),
            ),
          const SliverToBoxAdapter(child: SizedBox(height: 48)),
        ],
      ),
    );
  }
}

/// One entry, its number hung in the margin.
class _Entry extends StatelessWidget {
  final String text;

  const _Entry(this.text);

  @override
  Widget build(BuildContext context) {
    final body = Theme.of(context).reading.articleBody;
    final match = _Body._numbered.firstMatch(text);
    return Padding(
      padding: const EdgeInsets.only(bottom: 13),
      child: match == null
          ? Text(text, style: body)
          : Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: 46 * MediaQuery.textScalerOf(context).scale(1),
                  child: Text(
                    match[1]!,
                    style: body.copyWith(color: ScheduleScreen._accent),
                  ),
                ),
                Expanded(child: Text(match[2]!, style: body)),
              ],
            ),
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
          'There is no schedule by that number. The Constitution has twelve.',
          textAlign: TextAlign.center,
          style: Theme.of(
            context,
          ).textTheme.bodyMedium?.copyWith(color: AppColors.inkMuted),
        ),
      ),
    );
  }
}

/// Bookmark in the app bar, the same control the article screen has.
class _BookmarkButton extends StatelessWidget {
  final bool saved;
  final VoidCallback onPressed;

  const _BookmarkButton({required this.saved, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return IconButton(
      onPressed: onPressed,
      icon: Icon(saved ? Iconsax.bookmark : Iconsax.bookmark_copy),
      color: saved ? AppColors.chakra : null,
      tooltip: saved ? 'Remove bookmark' : 'Bookmark',
    );
  }
}

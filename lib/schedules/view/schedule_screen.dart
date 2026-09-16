import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:indian_constitution/providers.dart';
import 'package:indian_constitution/routes.dart';
import 'package:indian_constitution/schedules/model/schedule.dart';
import 'package:indian_constitution/shared/app_colors.dart';
import 'package:indian_constitution/shared/app_theme.dart';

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

    return Scaffold(
      appBar: AppBar(title: Text(schedule?.name ?? 'Schedule')),
      body: schedule == null
          ? const _Missing()
          : _Body(schedule: schedule, accent: _accent),
    );
  }
}

class _Body extends StatelessWidget {
  final Schedule schedule;
  final Color accent;

  const _Body({required this.schedule, required this.accent});

  @override
  Widget build(BuildContext context) {
    final reading = Theme.of(context).reading;

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 48),
      children: [
        Text(schedule.title, style: reading.articleTitle),
        const SizedBox(height: 10),
        Container(height: 2, width: 34, color: accent.withValues(alpha: 0.45)),
        const SizedBox(height: 14),

        // The authority the Schedule hangs off, and the way back into the text.
        // A Schedule read without knowing which article sends you here is a
        // list with no reason attached to it.
        if (schedule.articles.isNotEmpty) ...[
          Text('Referred to by', style: reading.meta),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final article in schedule.articles)
                ActionChip(
                  label: Text('Article $article'),
                  onPressed: () =>
                      context.push(AppRoute.articlePath(article)),
                ),
            ],
          ),
          const SizedBox(height: 22),
        ],

        for (final section in schedule.sections) ...[
          if (section.heading.isNotEmpty) ...[
            Text(section.heading, style: reading.articleLead),
            const SizedBox(height: 12),
          ],
          for (final entry in section.entries)
            Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: Text(entry, style: reading.articleBody),
            ),
          const SizedBox(height: 10),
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
          'There is no schedule by that number. The Constitution has twelve.',
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
            color: AppColors.inkMuted,
          ),
        ),
      ),
    );
  }
}

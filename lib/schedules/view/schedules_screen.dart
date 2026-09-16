import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:indian_constitution/library/model/library_ref.dart';
import 'package:indian_constitution/providers.dart';
import 'package:indian_constitution/routes.dart';
import 'package:indian_constitution/schedules/model/schedule.dart';
import 'package:indian_constitution/shared/app_colors.dart';
import 'package:indian_constitution/shared/app_theme.dart';
import 'package:indian_constitution/shared/section_tile.dart';
import 'package:indian_constitution/shared/status_badges.dart';

/// The twelve Schedules.
///
/// A panel rather than a route: `SectionPanels` keeps every section alive in
/// one stack under the home scroll view, and that hands its children unbounded
/// height. So this has to be intrinsically sized — a [Column], never a
/// scrollable of its own, which would throw on the unbounded height.
///
/// Every one of the twelve is here, with its text, generated from the official
/// 2024 edition by `scripts/build_schedules.py`.
class SchedulesScreen extends ConsumerWidget {
  const SchedulesScreen({super.key});

  /// The Schedules section's own hue, the one the dial shows its name in.
  static const _accent = Color(0xFF5E2449);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final reading = Theme.of(context).reading;
    final schedules = ref.watch(schedulesProvider);
    final progress = ref.watch(articleProgressProvider);

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('The lists behind the text', style: reading.articleTitle),
          const SizedBox(height: 9),
          Container(
            height: 2,
            width: 34,
            color: _accent.withValues(alpha: 0.45),
          ),
          const SizedBox(height: 14),
          Text(
            'Twelve schedules hold what the articles refer to but do not '
            'spell out — which States exist, who may legislate on what, and '
            'in which languages.',
            style: reading.articleLead.copyWith(fontSize: 16),
          ),
          const SizedBox(height: 22),

          // No loading state. The file is a bundled asset, so the wait is a
          // frame or two of disk read, and a spinner that flashes is worse
          // than a list that simply appears.
          for (final schedule in schedules.value ?? const <Schedule>[])
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: SectionTile(
                badge: '${schedule.number}',
                title: schedule.title,
                subtitle: '${schedule.name} · ${schedule.blurb}',
                accent: _accent,
                motif: TileMotif.ledger,
                onTap: () =>
                    context.push(AppRoute.schedulePath(schedule.number)),
                footer: StatusBadges.forItem(
                  progress,
                  LibraryRef.schedule(schedule.number),
                ),
              ),
            ),

          if (schedules.hasError)
            Text(
              'The schedules could not be read from this copy of the app.',
              style: reading.meta.copyWith(color: AppColors.danger),
            ),
        ],
      ),
    );
  }
}

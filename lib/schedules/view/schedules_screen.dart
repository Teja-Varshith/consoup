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
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const ListHeading('The twelve Schedules'),
          for (final schedule in schedules.value ?? const <Schedule>[])
            SectionTile(
              badge: '${schedule.number}',
              title: schedule.title,
              subtitle: schedule.blurb,
              accent: _accent,
              onTap: () => context.push(AppRoute.schedulePath(schedule.number)),
              footer: StatusBadges.forItem(
                progress,
                LibraryRef.schedule(schedule.number),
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

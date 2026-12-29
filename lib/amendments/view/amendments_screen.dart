import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:indian_constitution/amendments/model/amendment.dart';
import 'package:indian_constitution/library/model/library_ref.dart';
import 'package:indian_constitution/providers.dart';
import 'package:indian_constitution/routes.dart';
import 'package:indian_constitution/shared/app_colors.dart';
import 'package:indian_constitution/shared/app_theme.dart';
import 'package:indian_constitution/shared/section_tile.dart';
import 'package:indian_constitution/shared/status_badges.dart';

/// The amendments, in the order they were passed.
///
/// A panel rather than a route: `SectionPanels` keeps every section alive in one
/// stack under the home scroll view, and that hands its children unbounded
/// height. So this has to be intrinsically sized — a [Column], never a
/// scrollable of its own, which would throw on the unbounded height.
///
/// Generated from the official text; see `scripts/apply_updates.py`.
class AmendmentsScreen extends ConsumerWidget {
  const AmendmentsScreen({super.key});

  /// The Amendments section's own hue, the one the dial shows its name in.
  static const _accent = AppColors.saffron;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final reading = Theme.of(context).reading;
    final amendments = ref.watch(amendmentsProvider);
    final all = amendments.value ?? const <Amendment>[];
    final progress = ref.watch(articleProgressProvider);

    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ListHeading(
            'All ${all.length} amendments',
            trailing: Text('Newest first', style: reading.meta),
          ),
          for (final amendment in all.reversed)
            SectionTile(
              badge: '${amendment.number}',
              title: amendment.title,
              subtitle: '${amendment.year}',
              accent: _accent,
              onTap: () =>
                  context.push(AppRoute.amendmentPath(amendment.number)),
              footer: StatusBadges.forItem(
                progress,
                LibraryRef.amendment(amendment.number),
              ),
            ),
          if (amendments.hasError)
            Text(
              'The amendments could not be read from this copy of the app.',
              style: reading.meta.copyWith(color: AppColors.danger),
            ),
        ],
      ),
    );
  }
}

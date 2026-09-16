import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:indian_constitution/amendments/model/amendment.dart';
import 'package:indian_constitution/library/model/library_ref.dart';
import 'package:indian_constitution/providers.dart';
import 'package:indian_constitution/routes.dart';
import 'package:indian_constitution/shared/app_colors.dart';
import 'package:indian_constitution/shared/app_theme.dart';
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

    // Neighbours in the list rather than number ± 1: twenty amendments are not
    // in the dataset, and stepping should never land on a missing one.
    StepTarget? step(int at) => at < 0 || at >= all.length
        ? null
        : StepTarget(
            path: AppRoute.amendmentPath(all[at].number),
            label: '${all[at].ordinal} Amendment',
          );

    return Scaffold(
      appBar: AppBar(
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
      body: amendment == null ? const _Missing() : _Body(amendment: amendment),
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

class _Body extends StatelessWidget {
  final Amendment amendment;

  const _Body({required this.amendment});

  static const _accent = AppColors.saffron;

  /// Grouped so the page reads as three statements rather than one long list.
  static const _order = ['inserted', 'substituted', 'omitted', 'amended'];

  static const _headings = {
    'inserted': 'Articles it added',
    'substituted': 'Articles it rewrote',
    'omitted': 'Articles it removed',
    'amended': 'Articles it otherwise changed',
  };

  @override
  Widget build(BuildContext context) {
    final reading = Theme.of(context).reading;

    final grouped = <String, List<AmendmentChange>>{};
    for (final change in amendment.changes) {
      grouped.putIfAbsent(change.action, () => []).add(change);
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 48),
      children: [
        Text(amendment.name, style: reading.articleTitle),
        const SizedBox(height: 10),
        Container(height: 2, width: 34, color: _accent.withValues(alpha: 0.45)),
        const SizedBox(height: 14),

        Text(
          amendment.summary,
          style: reading.articleLead.copyWith(fontSize: 16),
        ),

        if (amendment.commencement case final commenced?) ...[
          const SizedBox(height: 10),
          Text(commenced, style: reading.meta),
        ],

        const SizedBox(height: 26),

        for (final action in _order)
          if (grouped[action] case final changes?) ...[
            Text(_headings[action]!, style: reading.meta),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final change in changes)
                  ActionChip(
                    label: Text('Article ${change.article}'),
                    onPressed: () =>
                        context.push(AppRoute.articlePath(change.article)),
                  ),
              ],
            ),
            const SizedBox(height: 20),
          ],

        // Said plainly rather than left to be inferred from a short list. The
        // dataset records the articles the official text footnotes against this
        // Act; an amendment that rewrote a whole Part carries one footnote for
        // the Part, not one per article inside it.
        Text(
          'Listed from the footnotes of the official text. An amendment that '
          'replaced a whole Part is noted once against that Part, so the list '
          'above may be shorter than everything it changed.',
          style: reading.meta,
        ),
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

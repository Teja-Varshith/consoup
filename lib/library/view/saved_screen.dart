import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:indian_constitution/amendments/model/amendment.dart';
import 'package:indian_constitution/articles/model/article.dart';
import 'package:indian_constitution/library/model/library_ref.dart';
import 'package:indian_constitution/providers.dart';
import 'package:indian_constitution/routes.dart';
import 'package:indian_constitution/schedules/model/schedule.dart';
import 'package:indian_constitution/shared/app_colors.dart';
import 'package:indian_constitution/shared/app_theme.dart';
import 'package:indian_constitution/shared/status_badges.dart';

/// Which list the page is showing.
enum _Collection { bookmarked, read }

/// Everything the reader has bookmarked or read, across articles, amendments
/// and schedules, in one place.
///
/// Two lists — Bookmarked and Read — each narrowed by kind. Both come from the
/// one progress document every reading screen already writes to, so there is
/// nothing to keep in step: bookmark an amendment and it is here.
class SavedScreen extends ConsumerStatefulWidget {
  const SavedScreen({super.key});

  @override
  ConsumerState<SavedScreen> createState() => _SavedScreenState();
}

class _SavedScreenState extends ConsumerState<SavedScreen> {
  var _collection = _Collection.bookmarked;

  /// Null for all kinds.
  LibraryKind? _kind;

  @override
  Widget build(BuildContext context) {
    final progress = ref.watch(articleProgressProvider);
    final reading = Theme.of(context).reading;

    final keys = _collection == _Collection.bookmarked
        ? progress.bookmarked
        : progress.read;

    final entries = _resolve(keys);

    // Counted from what resolves, not from the raw stored lists, so the number
    // on a segment always matches the rows under it.
    final bookmarkedCount = _resolve(progress.bookmarked).length;
    final readCount = _resolve(progress.read).length;
    final shown = _kind == null
        ? entries
        : entries.where((e) => e.ref.kind == _kind).toList();

    int countOf(LibraryKind? kind) => kind == null
        ? entries.length
        : entries.where((e) => e.ref.kind == kind).length;

    return Scaffold(
      backgroundColor: AppColors.paper,
      appBar: AppBar(title: const Text('Saved')),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: SegmentedButton<_Collection>(
              segments: [
                ButtonSegment(
                  value: _Collection.bookmarked,
                  label: Text('Bookmarked · $bookmarkedCount'),
                ),
                ButtonSegment(
                  value: _Collection.read,
                  label: Text('Read · $readCount'),
                ),
              ],
              selected: {_collection},
              showSelectedIcon: false,
              onSelectionChanged: (value) =>
                  setState(() => _collection = value.first),
            ),
          ),

          SizedBox(
            height: 52,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              children: [
                for (final kind in <LibraryKind?>[null, ...LibraryKind.values])
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(
                        '${kind?.plural ?? 'All'} · ${countOf(kind)}',
                      ),
                      selected: _kind == kind,
                      showCheckmark: false,
                      onSelected: (_) => setState(() => _kind = kind),
                    ),
                  ),
              ],
            ),
          ),

          const Divider(height: 1, color: AppColors.rule),

          Expanded(
            child: shown.isEmpty
                ? _Empty(collection: _collection, kind: _kind)
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 14, 16, 32),
                    itemCount: shown.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final entry = shown[index];
                      return _SavedTile(
                        entry: entry,
                        read: progress.isRead(entry.ref.key),
                        saved: progress.isBookmarked(entry.ref.key),
                      );
                    },
                  ),
          ),

          if (ref.watch(articlesProvider).isLoading ||
              ref.watch(amendmentsProvider).isLoading ||
              ref.watch(schedulesProvider).isLoading)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
              child: Text(
                'Some saved items are still loading.',
                style: reading.meta,
              ),
            ),
        ],
      ),
    );
  }

  /// Turns stored keys into things that can be shown and opened, in reading
  /// order: articles as the Constitution sets them out, then amendments and
  /// schedules by number.
  ///
  /// A key that no longer matches anything — an article dropped from a future
  /// corpus, say — is left out rather than shown as a broken row.
  List<_Entry> _resolve(Set<String> keys) {
    final articles = ref.watch(articlesProvider).value ?? const <Article>[];
    final amendments =
        ref.watch(amendmentsProvider).value ?? const <Amendment>[];
    final schedules = ref.watch(schedulesProvider).value ?? const <Schedule>[];

    final out = <_Entry>[];

    for (var i = 0; i < articles.length; i++) {
      final article = articles[i];
      if (!keys.contains(article.number)) continue;
      out.add(
        _Entry(
          ref: LibraryRef.article(article.number),
          badge: article.number == '0' ? 'P' : article.number,
          title: article.title,
          subtitle: article.number == '0' ? 'Preamble' : article.label,
          path: AppRoute.articlePath(article.number),
        ),
      );
    }

    for (final amendment in amendments) {
      final item = LibraryRef.amendment(amendment.number);
      if (!keys.contains(item.key)) continue;
      out.add(
        _Entry(
          ref: item,
          badge: '${amendment.number}',
          title: '${amendment.ordinal} Amendment, ${amendment.year}',
          subtitle: amendment.summary,
          path: AppRoute.amendmentPath(amendment.number),
        ),
      );
    }

    for (final schedule in schedules) {
      final item = LibraryRef.schedule(schedule.number);
      if (!keys.contains(item.key)) continue;
      out.add(
        _Entry(
          ref: item,
          badge: '${schedule.number}',
          title: schedule.title,
          subtitle: schedule.name,
          path: AppRoute.schedulePath(schedule.number),
        ),
      );
    }

    return out;
  }
}

class _Entry {
  final LibraryRef ref;
  final String badge;
  final String title;
  final String subtitle;
  final String path;

  const _Entry({
    required this.ref,
    required this.badge,
    required this.title,
    required this.subtitle,
    required this.path,
  });
}

class _SavedTile extends StatelessWidget {
  final _Entry entry;
  final bool read;
  final bool saved;

  const _SavedTile({
    required this.entry,
    required this.read,
    required this.saved,
  });

  /// Each kind in the colour its section wears on the home dial, so a mixed
  /// list still reads at a glance.
  Color get _accent => switch (entry.ref.kind) {
    LibraryKind.article => AppColors.seal,
    LibraryKind.amendment => AppColors.saffron,
    LibraryKind.schedule => const Color(0xFF5E2449),
  };

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final accent = _accent;

    return Material(
      color: AppColors.surface,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: AppColors.rule),
      ),
      child: InkWell(
        onTap: () => context.push(entry.path),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 12, 10, 12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 48,
                height: 40,
                padding: const EdgeInsets.symmetric(horizontal: 5),
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(9),
                  border: Border.all(color: accent.withValues(alpha: 0.22)),
                ),
                child: Center(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      entry.badge,
                      style: textTheme.titleMedium?.copyWith(
                        fontSize: 15,
                        height: 1,
                        fontWeight: FontWeight.w700,
                        color: accent,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      entry.ref.kind.label.toUpperCase(),
                      style: textTheme.labelSmall?.copyWith(
                        fontSize: 10,
                        letterSpacing: 1,
                        fontWeight: FontWeight.w700,
                        color: accent,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      entry.title,
                      style: textTheme.titleMedium?.copyWith(
                        fontSize: 15.5,
                        height: 1.28,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 3),
                    Text(
                      entry.subtitle,
                      style: textTheme.bodySmall?.copyWith(fontSize: 12.5),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 8),
                    StatusBadges(read: read, saved: saved),
                  ],
                ),
              ),
              const Icon(
                Icons.chevron_right_rounded,
                color: AppColors.inkMuted,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Empty extends StatelessWidget {
  final _Collection collection;
  final LibraryKind? kind;

  const _Empty({required this.collection, required this.kind});

  @override
  Widget build(BuildContext context) {
    final reading = Theme.of(context).reading;
    final what =
        kind?.plural.toLowerCase() ?? 'articles, amendments or schedules';
    final bookmarked = collection == _Collection.bookmarked;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              bookmarked ? Iconsax.bookmark_copy : Iconsax.tick_circle_copy,
              size: 40,
              color: AppColors.inkMuted,
            ),
            const SizedBox(height: 14),
            Text(
              bookmarked ? 'Nothing bookmarked yet' : 'Nothing marked read yet',
              style: reading.articleTitle.copyWith(fontSize: 19),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              bookmarked
                  ? 'Tap the bookmark on any of the $what to keep it here.'
                  : 'Use "Mark as read" at the foot of any of the $what.',
              style: reading.meta,
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

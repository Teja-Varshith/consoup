import 'package:flutter/material.dart';
import 'package:indian_constitution/library/model/library_ref.dart';
import 'package:indian_constitution/shared/app_colors.dart';
import 'package:indian_constitution/shared/app_theme.dart';

/// One line of an index: a number, what it is called, and a note under it.
///
/// Set like the contents page of a book. The numbers hang in their own column,
/// a hairline divides one entry from the next, and nothing is boxed. Every list
/// in the app is made of these.
class SectionTile extends StatelessWidget {
  /// 'IV', '21A', '86'. Shrinks to fit so the titles keep one left edge.
  final String badge;
  final String title;

  /// Empty for no second line.
  final String subtitle;

  /// Colours the number, and the progress rule where there is one.
  final Color accent;

  /// Says why the entry is spent: 'Repealed'. Greys the row.
  final String? flag;

  /// Share already read, 0 to 1.
  final double? progress;
  final VoidCallback? onTap;
  final Widget? footer;
  final int titleLines;

  const SectionTile({
    super.key,
    required this.badge,
    required this.title,
    this.subtitle = '',
    required this.accent,
    this.flag,
    this.progress,
    this.onTap,
    this.footer,
    this.titleLines = 3,
  });

  static const numberWidth = 56.0;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final spent = flag != null;
    final note = [?flag, if (subtitle.isNotEmpty) subtitle].join(' · ');
    final done = progress ?? 0;

    return InkWell(
      onTap: onTap,
      child: DecoratedBox(
        decoration: const BoxDecoration(
          border: Border(bottom: BorderSide(color: AppColors.rule)),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 15),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: numberWidth,
                child: Padding(
                  padding: const EdgeInsets.only(right: 12),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      badge,
                      style: text.titleLarge?.copyWith(
                        fontSize: 20,
                        height: 1.15,
                        fontWeight: FontWeight.w700,
                        color: spent ? AppColors.inkMuted : accent,
                      ),
                    ),
                  ),
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: titleLines,
                      overflow: TextOverflow.ellipsis,
                      style: text.titleMedium?.copyWith(
                        fontSize: 16.5,
                        height: 1.32,
                        color: spent ? AppColors.inkMuted : AppColors.ink,
                      ),
                    ),
                    if (note.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(note, style: Theme.of(context).reading.meta),
                    ],
                    if (footer case final footer?) ...[
                      const SizedBox(height: 8),
                      footer,
                    ],
                    if (done > 0) ...[
                      const SizedBox(height: 10),
                      LinearProgressIndicator(
                        value: done.clamp(0.0, 1.0),
                        minHeight: 2,
                        color: accent,
                        backgroundColor: AppColors.rule,
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A heading over a group of rows.
class ListHeading extends StatelessWidget {
  final String text;
  final Widget? trailing;

  const ListHeading(this.text, {super.key, this.trailing});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.only(top: 28, bottom: 10),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: AppColors.ink, width: 1.4)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: Text(text, style: Theme.of(context).textTheme.titleLarge),
          ),
          ?trailing,
        ],
      ),
    );
  }
}

/// The colour each kind of thing wears wherever kinds are mixed.
Color accentOf(LibraryKind kind) => switch (kind) {
  LibraryKind.article => AppColors.seal,
  LibraryKind.amendment => AppColors.saffron,
  LibraryKind.schedule => const Color(0xFF5E2449),
};

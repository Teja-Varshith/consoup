import 'package:flutter/material.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:indian_constitution/articles/model/article_progress.dart';
import 'package:indian_constitution/library/model/library_ref.dart';
import 'package:indian_constitution/shared/app_colors.dart';

/// "Read" and "Saved", as small tinted labels.
///
/// One style for every tile in the app — Parts' articles, amendments,
/// schedules and the Saved page — so the same state always looks the same.
///
/// These replace an outlined grey pill and a bare 15px bookmark glyph that sat
/// beside the article title. That version was built to stay out of the way,
/// and did it too well: grey on parchment was hard to see at all, the two marks
/// were different shapes, and wedging them beside a thirty-word heading
/// squeezed the heading. Now both are the same height and shape, each carries
/// a filled icon and a word in its own colour on a pale wash of that colour,
/// and they sit on a line of their own.
class StatusBadges extends StatelessWidget {
  final bool read;
  final bool saved;

  const StatusBadges({super.key, required this.read, required this.saved});

  /// The badges for one item in the library, or null when it has neither —
  /// so a tile can pass the result straight to an optional slot.
  static Widget? forItem(ArticleProgress progress, LibraryRef item) {
    final read = progress.isRead(item.key);
    final saved = progress.isBookmarked(item.key);
    return read || saved ? StatusBadges(read: read, saved: saved) : null;
  }

  @override
  Widget build(BuildContext context) {
    if (!read && !saved) return const SizedBox.shrink();

    return Wrap(
      spacing: 6,
      runSpacing: 6,
      children: [
        if (read)
          const _Badge(
            icon: Iconsax.tick_circle,
            label: 'Read',
            color: AppColors.seal,
          ),
        if (saved)
          const _Badge(
            icon: Iconsax.bookmark,
            label: 'Saved',
            color: AppColors.chakra,
          ),
      ],
    );
  }
}

class _Badge extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;

  const _Badge({required this.icon, required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 22,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.09),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: color.withValues(alpha: 0.28)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: color),
          const SizedBox(width: 4),
          Text(
            label,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
              fontSize: 11,
              height: 1,
              letterSpacing: 0.2,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:indian_constitution/shared/app_colors.dart';

/// One step either side of something in a sequence.
class StepTarget {
  /// Where the step goes — replaced, not pushed, so stepping through forty
  /// articles does not stack forty screens under the back button.
  final String path;

  /// Said by the arrow's tooltip: "Article 22", "Part IV".
  final String label;

  const StepTarget({required this.path, required this.label});
}

/// The bar along the foot of a reading screen: back, something, forward.
///
/// This is the Part stepper's design, lifted out so every sequence in the app
/// uses it — Parts, articles, amendments and schedules. A flat 52-point strip
/// on the surface colour under a hairline rule, plain chevrons at either edge,
/// and whatever the screen needs in the middle: the Part's name on the Part
/// screen, the read toggle everywhere else.
///
/// The articles used to have a taller bar of their own, with boxed arrow
/// buttons around a full-width "Mark as read" button. Moving between Parts and
/// moving between articles are the same gesture, and they now look like it.
///
/// An arrow with nowhere to go stays in place, dimmed, rather than vanishing —
/// a button that disappears at the ends of a sequence shifts everything beside
/// it every time you reach one.
class StepBar extends StatelessWidget {
  final StepTarget? previous;
  final StepTarget? next;
  final Widget center;

  const StepBar({
    super.key,
    required this.previous,
    required this.next,
    required this.center,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      shape: const Border(top: BorderSide(color: AppColors.rule)),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 52,
          child: Row(
            children: [
              _Arrow(icon: Icons.chevron_left_rounded, to: previous),
              Expanded(child: Center(child: center)),
              _Arrow(icon: Icons.chevron_right_rounded, to: next),
            ],
          ),
        ),
      ),
    );
  }
}

class _Arrow extends StatelessWidget {
  final IconData icon;
  final StepTarget? to;

  const _Arrow({required this.icon, required this.to});

  @override
  Widget build(BuildContext context) {
    final to = this.to;

    return SizedBox(
      width: 52,
      child: IconButton(
        onPressed: to == null ? null : () => context.pushReplacement(to.path),
        icon: Icon(icon),
        iconSize: 26,
        color: AppColors.chakra,
        disabledColor: AppColors.inkMuted.withValues(alpha: 0.35),
        tooltip: to?.label,
      ),
    );
  }
}

/// The centre of a [StepBar] on a reading screen.
///
/// Compact enough for the bar's 52 points, and unmistakable in both states:
/// green and ticked once read, plain ink and an open circle before.
class ReadToggle extends StatelessWidget {
  final bool read;
  final VoidCallback onPressed;

  const ReadToggle({super.key, required this.read, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    final color = read ? AppColors.seal : AppColors.inkSoft;

    return TextButton.icon(
      onPressed: onPressed,
      style: TextButton.styleFrom(
        foregroundColor: color,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        minimumSize: const Size(0, 38),
        backgroundColor: read ? AppColors.seal.withValues(alpha: 0.09) : null,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        textStyle: Theme.of(
          context,
        ).textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w700),
      ),
      icon: Icon(
        read ? Iconsax.tick_circle : Iconsax.tick_circle_copy,
        size: 18,
      ),
      label: Text(read ? 'Read' : 'Mark as read'),
    );
  }
}

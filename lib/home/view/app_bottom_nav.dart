import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:indian_constitution/routes.dart';
import 'package:indian_constitution/shared/app_colors.dart';

/// Where you are in the app.
///
/// Deliberately *not* the parts of the Constitution. `ConstitutionSection` calls
/// this out: the dial owns what you are reading inside Home, and this bar owns
/// which part of the app you are in. Putting Articles or Amendments here as well
/// would give one place two controls that could disagree.
enum AppDestination {
  home('Home', Iconsax.home_2_copy, Iconsax.home_2),
  today('Today', Iconsax.calendar_1_copy, Iconsax.calendar_1),
  search('Search', Iconsax.search_normal_1_copy, Iconsax.search_normal_1),
  bills('Bills', Iconsax.document_text_copy, Iconsax.document_text),
  saved('Saved', Iconsax.bookmark_copy, Iconsax.bookmark);

  final String label;

  /// The line drawing, for a destination you are not on.
  final IconData icon;

  /// The filled one, for the destination you are.
  ///
  /// Iconsax draws every glyph twice: `bookmark` is the filled one and
  /// `bookmark_copy` the outline — the plain name is the *heavier* weight,
  /// which is the opposite of how it reads. Line says "not here" and filled
  /// says "here", which is the whole of what this bar has to convey, so the
  /// pairs are passed round this way deliberately.
  final IconData activeIcon;

  const AppDestination(this.label, this.icon, this.activeIcon);
}

/// The tabs across the foot of the shell.
///
/// Plain and always labelled: icon over name, every tab named all the time, the
/// one you are on picked out in ink while the rest sit muted. It is the bar
/// every app on the phone already has, which is the point — the foot of the
/// screen is not where this app should be inventing anything.
///
/// Material's own [BottomNavigationBar] in `fixed` mode is that bar, so it does
/// the work rather than a package or a hand-rolled row. It brings its own
/// surface, its own height and the system's gesture inset; all this adds is the
/// hairline rule above it — the way everything else in the app divides — the
/// app's ink and parchment, and Iconsax in place of Material's icons.
class AppBottomNav extends StatelessWidget {
  /// The destination showing.
  final AppDestination current;

  const AppBottomNav({super.key, this.current = AppDestination.home});

  static const _destinations = AppDestination.values;

  void _open(BuildContext context, AppDestination destination) {
    if (destination == current) return;
    // Home stays underneath with its place kept; the others sit over it one at
    // a time, so back always returns there.
    final path = switch (destination) {
      AppDestination.home => null,
      AppDestination.today => AppRoute.today,
      AppDestination.search => AppRoute.search,
      AppDestination.bills => AppRoute.bills,
      AppDestination.saved => AppRoute.saved,
    };
    if (path == null) {
      context.canPop() ? context.pop() : context.go(AppRoute.home);
    } else if (current == AppDestination.home) {
      context.push(path);
    } else {
      context.pushReplacement(path);
    }
  }

  @override
  Widget build(BuildContext context) {
    final label = Theme.of(context).textTheme.labelSmall;

    return DecoratedBox(
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: AppColors.rule)),
      ),
      child: SizedBox(
        height: 64,
        child: BottomNavigationBar(
          currentIndex: _destinations.indexOf(current),
          onTap: (index) => _open(context, _destinations[index]),
          // Fixed, not shifting: every tab keeps its name and its place. Shifting
          // hides the labels of the tabs you are not on, which is the one thing
          // this bar exists to show.
          type: BottomNavigationBarType.fixed,
          backgroundColor: AppColors.surface,
          // The rule above does the separating. An elevation shadow here would
          // sit on top of it and say the same thing twice.
          elevation: 0,
          selectedItemColor: AppColors.chakra,
          unselectedItemColor: AppColors.inkMuted,
          iconSize: 21,
          // One size for both. Material's default grows the selected label, which
          // shoves its neighbours sideways every time you change tab; weight,
          // colour and the icon filling in are enough to say which one is live.
          // (The widget's own `selectedFontSize` is ignored once a label style
          // carries a size of its own, so it is set here and only here.)
          selectedLabelStyle: label?.copyWith(
            fontSize: 11,
            fontWeight: FontWeight.w700,
          ),
          unselectedLabelStyle: label?.copyWith(
            fontSize: 11,
            fontWeight: FontWeight.w500,
          ),
          items: [
            for (final destination in _destinations)
              BottomNavigationBarItem(
                icon: Icon(destination.icon),
                activeIcon: Icon(destination.activeIcon),
                label: destination.label,
              ),
          ],
        ),
      ),
    );
  }
}

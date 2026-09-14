import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:indian_constitution/amendments/view/amendments_screen.dart';
import 'package:indian_constitution/articles/view/articles_screen.dart';
import 'package:indian_constitution/home/model/constitution_section.dart';
import 'package:indian_constitution/home/view/section_dial.dart';
import 'package:indian_constitution/judgements/view/judgements_screen.dart';
import 'package:indian_constitution/preamble/view/preamble_screen.dart';
import 'package:indian_constitution/providers.dart';
import 'package:indian_constitution/schedules/view/schedules_screen.dart';

/// The body below the section bar.
///
/// Every screen stays in the tree rather than being swapped out, so each keeps
/// its state — the Preamble's chosen version, a list's filters — and leaving a
/// section does not reset it.
///
/// Deliberately *not* an [IndexedStack], which was the obvious way to do that
/// and the wrong one: it lays out all of its children and takes the height of
/// the tallest. With the Parts list running to twenty-six tiles, every other
/// section inherited its height and scrolled hundreds of pixels past its own
/// last line. [Visibility] with `maintainState` keeps the same screens alive
/// while reporting nothing for the hidden ones, so the panel is only ever as
/// tall as the section you are reading.
///
/// Children come from [ConstitutionSection.values] in enum order, which is the
/// same order the bar builds its tabs in — the two cannot drift.
class SectionPanels extends ConsumerWidget {
  const SectionPanels({super.key});

  /// Clearance under the last panel, carried *inside* the sheet so the sheet
  /// runs to the end of the content instead of stopping at the last line of
  /// text and leaving a seam across the page.
  ///
  /// Breathing room only. The bottom bar is a [Scaffold] slot, so the scroll
  /// view already ends above it, and the bar takes the system's gesture inset
  /// itself — neither has to be added here.
  static const bottomInset = 40.0;

  /// Every section's screen. Exhaustive on purpose: adding a case to
  /// [ConstitutionSection] breaks the build here until it has one, instead of
  /// silently shifting the indices of every panel after it.
  ///
  /// Each screen owns its own feature folder and is edited there. What they all
  /// have to honour is the sizing rule below — no scrollable of their own.
  static Widget _panelFor(ConstitutionSection section) {
    return switch (section) {
      ConstitutionSection.preamble => const PreambleScreen(),
      ConstitutionSection.articles => const ArticlesScreen(),
      ConstitutionSection.amendments => const AmendmentsScreen(),
      ConstitutionSection.judgements => const JudgementsScreen(),
      ConstitutionSection.schedules => const SchedulesScreen(),
    };
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selected = ref.watch(selectedSectionProvider);

    // The sheet the tabs cut into. It reads `sheetColor` from the same
    // extension the active tab does, which is what keeps the two continuous —
    // and it animates on the same curve, so the tab and the page beneath it
    // change together rather than one chasing the other.
    return AnimatedContainer(
      duration: SectionDial.transition,
      curve: SectionDial.curve,
      color: selected.sheetColor,
      padding: const EdgeInsets.only(bottom: bottomInset),
      // The stack inherits the scroll view's unbounded height, so every screen
      // has to be intrinsically sized — a Column, or a shrink-wrapped list. A
      // screen with its own unbounded scrollable throws.
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          for (final section in ConstitutionSection.values)
            Visibility(
              visible: section == selected,
              // Keeps the screen's state without laying it out: offstage, it
              // reports no size and no intrinsic height, so it cannot stretch
              // the panel past the one section on show.
              maintainState: true,
              child: _panelFor(section),
            ),
        ],
      ),
    );
  }
}

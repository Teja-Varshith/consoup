import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_advanced_drawer/flutter_advanced_drawer.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:indian_constitution/home/model/constitution_section.dart';
import 'package:indian_constitution/home/view/app_bottom_nav.dart';
import 'package:indian_constitution/home/view/app_drawer.dart';
import 'package:indian_constitution/home/view/banner_carousel.dart';
import 'package:indian_constitution/home/view/section_dial.dart';
import 'package:indian_constitution/home/view/section_panels.dart';
import 'package:indian_constitution/providers.dart';
import 'package:indian_constitution/quiz/view/quiz_banner.dart';
import 'package:indian_constitution/shared/app_colors.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Sign-out progress comes from the shared controller — the screen no
    // longer keeps its own copy of a flag the controller already tracks.
    final isSigningOut = ref.watch(authControllerProvider).isSigningOut;
    final drawerController = ref.watch(drawerControllerProvider);

    return PopScope(
      canPop: !isSigningOut,
      // The default for the page: dark status-bar icons over parchment. The
      // carousel overrides this with light icons for as long as a banner is
      // the thing sitting under the status bar.
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: const SystemUiOverlayStyle(
          statusBarColor: Colors.transparent,
          statusBarIconBrightness: Brightness.dark,
          statusBarBrightness: Brightness.light,
        ),
        child: AdvancedDrawer(
          controller: drawerController,
          backdropColor: AppColors.chakraDeep,
          animationCurve: Curves.easeOutCubic,
          animationDuration: const Duration(milliseconds: 280),
          openRatio: 0.72,
          openScale: 0.86,
          // Drag-to-open is a horizontal gesture and the banner is a
          // horizontal PageView. Left enabled the two fight each other and
          // swiping the carousel becomes unreliable, so the menu button is
          // the only way in.
          disabledGestures: false,
          // Opens from the right, under the menu button that raises it.
          rtlOpening: true,
          drawer: const AppDrawer(),
          // The package decorates the child but does not clip it, so without
          // this the banner's square corners cut through the rounded page
          // while the drawer is out. Clipping only while open — a permanent
          // ClipRRect would round the banner at rest, and the banner is meant
          // to bleed to the screen edges.
          child: ValueListenableBuilder<AdvancedDrawerValue>(
            valueListenable: drawerController,
            builder: (context, value, child) => ClipRRect(
              borderRadius: BorderRadius.circular(value.visible ? 22 : 0),
              child: child,
            ),
            child: Scaffold(
              // No app bar: the carousel is the top of the screen and runs
              // under the status bar, carrying the wordmark and the menu
              // button itself. The scroll view has no horizontal padding, so
              // the banners bleed to both edges; everything below supplies its
              // own gutter.
              //
              // Top-level destinations only — the dial below the banner owns
              // which part of the Constitution is on show, and the two must not
              // compete for the same places.
              bottomNavigationBar: const AppBottomNav(),
              // The section's wash sits behind the whole page, not just behind
              // the dial and the panel. The carousel reserves a strip under
              // the banner for the overhanging CTA and paints nothing there,
              // so without this that strip showed the scaffold's plain paper
              // and cut a pale band between the banner and the dial.
              body: AnimatedContainer(
                duration: SectionDial.transition,
                curve: SectionDial.curve,
                color: ref.watch(selectedSectionProvider).sheetColor,
                child: CustomScrollView(
                  slivers: [
                    const SliverToBoxAdapter(child: BannerCarousel()),
                    // Not pinned: the dial is a thing you turn, and parking it
                    // under the status bar while the page slid behind it would
                    // break that.
                    const SliverToBoxAdapter(child: SectionDial()),
                    const SliverToBoxAdapter(child: QuizBanner()),
                    // Exactly as tall as the section on show, and no taller.
                    //
                    // This was a SliverFillRemaining, which forces its child to
                    // a *tight* height measured from `getMaxIntrinsicHeight`.
                    // Anything whose real layout height differs from the
                    // intrinsic it reports — an AnimatedSize part way through
                    // an animation, say — then overflows that box and stripes
                    // the screen. Nothing needs filling here anyway: the wash
                    // behind this scroll view is already the sheet's own
                    // colour, so a short section leaves no seam to cover.
                    const SliverToBoxAdapter(child: SectionPanels()),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

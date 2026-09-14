import 'package:awesome_snackbar_content/awesome_snackbar_content.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:indian_constitution/main.dart';
import 'package:indian_constitution/providers.dart';
import 'package:indian_constitution/shared/app_colors.dart';

/// The CONSOUP wordmark and the two chrome buttons, floated over the banner.
///
/// Mounted as a fixed layer of the carousel's [Stack] rather than inside a
/// slide, so it stays put while banners move behind it — the same arrangement
/// the CTA pill uses.
///
/// Monochrome throughout, for the same reason the CTA is: it has to read
/// identically over every `BannerPalette`.
class BannerTopBar extends ConsumerWidget {
  const BannerTopBar({super.key});

  /// Air between the status bar and the top of the bar.
  static const gap = 8.0;

  static const height = 42.0;

  /// Air between the bottom of the bar and whatever the banner puts below it.
  static const clearance = 14.0;

  /// What the bar occupies below the status bar. `BannerCard` pushes its text
  /// down by this much, so a headline can never ride up under the buttons.
  static const reserved = gap + height + clearance;

  /// Nothing behind these buttons exists yet, so they say so rather than
  /// navigating nowhere — the same placeholder the carousel uses for a banner
  /// whose route has not been built.
  void _comingSoon(String title) {
    showSnackbar(
      title,
      'This section is still being built. It will open here soon.',
      ContentType.help,
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        const _ConsoupWordmark(),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _BannerIconButton(
              icon: Iconsax.notification,
              tooltip: 'Notifications',
              onTap: () => _comingSoon('Notifications'),
            ),
            const SizedBox(width: 10),
            _BannerIconButton(
              // Material's, not Iconsax's: `Iconsax.menu` draws a 2x2 dot grid
              // rather than the three bars this wants.
              icon: Icons.menu_rounded,
              tooltip: 'Menu',
              onTap: () => ref.read(drawerControllerProvider).showDrawer(),
            ),
          ],
        ),
      ],
    );
  }
}

/// The app's name on a tiranga chip: saffron, white and green running left to
/// right under the type.
///
/// Set in Lora, the editorial serif the rest of the app uses for titles, and
/// inked in the chakra navy — the flag's own fourth colour, and the only one
/// that stays readable across all three bands.
///
/// The plaque is a rounded rectangle, not a stadium, so it reads as a seal
/// beside the two round buttons instead of as a third button. It is also the
/// one bright thing up here: the buttons stay black so the chip is clearly the
/// mark and they are clearly chrome.
///
/// Type for now. When a logo asset lands, swap the [Text] below for the image
/// and keep the plaque — the gradient is what separates the mark from every
/// `BannerPalette` behind it. Anything dropped in here has
/// [BannerTopBar.height] to fill and should stay under about half the screen
/// width so the buttons keep their room.
class _ConsoupWordmark extends StatelessWidget {
  const _ConsoupWordmark();

  /// Brighter than [AppColors.seal], which is a text colour and too dark to
  /// carry dark type on top of it. This is the flag green opened up until the
  /// navy clears a comfortable contrast ratio against it.
  static const _green = Color(0xFF13A653);

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: [AppColors.saffronBright, Colors.white, _green],
          stops: [0, 0.5, 1],
        ),
        borderRadius: BorderRadius.circular(11),
        boxShadow: const [
          BoxShadow(
            color: Color(0x4D000000),
            blurRadius: 12,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        child: Text(
          'CONSOUP',
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            letterSpacing: 1.8,
            color: AppColors.chakraDeep,
            height: 1,
          ),
        ),
      ),
    );
  }
}

/// A round black button with a white hairline — the CTA pill's construction at
/// icon size, but with a quieter ring. The CTA stays the loudest thing on the
/// banner; these are chrome.
class _BannerIconButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  const _BannerIconButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: DecoratedBox(
        decoration: const BoxDecoration(
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: Color(0x33000000),
              blurRadius: 10,
              offset: Offset(0, 3),
            ),
          ],
        ),
        child: Material(
          color: Colors.black,
          clipBehavior: Clip.antiAlias,
          shape: StadiumBorder(
            side: BorderSide(
              color: Colors.white.withValues(alpha: 0.55),
              width: 1.1,
            ),
          ),
          child: InkWell(
            onTap: onTap,
            child: SizedBox.square(
              dimension: BannerTopBar.height,
              child: Icon(icon, size: 20, color: Colors.white),
            ),
          ),
        ),
      ),
    );
  }
}

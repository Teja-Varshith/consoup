import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:indian_constitution/auth/view/sign_in_gate.dart';
import 'package:indian_constitution/home/model/constitution_section.dart';
import 'package:indian_constitution/providers.dart';
import 'package:indian_constitution/routes.dart';
import 'package:indian_constitution/shared/app_colors.dart';
import 'package:indian_constitution/shared/official_source.dart';
import 'package:indian_constitution/shared/user_avatar.dart';

/// Confirms, then signs out.
///
/// Top-level so the drawer and the home screen's profile card drive the same
/// dialog and the same controller call rather than each keeping a copy that
/// can drift.
Future<void> confirmSignOut(BuildContext context, WidgetRef ref) async {
  final shouldSignOut = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: const Text('Sign out?'),
      content: const Text(
        'You will need to sign in again to get back to your progress.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(false),
          child: const Text('Stay signed in'),
        ),
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(true),
          style: TextButton.styleFrom(foregroundColor: AppColors.danger),
          child: const Text('Sign out'),
        ),
      ],
    ),
  );

  if (shouldSignOut != true) return;
  // No `mounted` check needed on a BuildContext we do not touch again — the
  // controller owns the rest of the flow, including error reporting.
  await ref.read(authControllerProvider.notifier).signOut();
}

/// The slide-out menu behind the home shell.
///
/// It sits *under* the scaled-down page rather than over it, so it is the
/// darkest surface in the app — ink on paper inverted. That is also the one
/// place the flag's true colours belong at full strength.
class AppDrawer extends ConsumerWidget {
  const AppDrawer({super.key});

  static const _foreground = AppColors.surface;

  /// Turns the home dial to a section and closes the menu.
  void _show(WidgetRef ref, ConstitutionSection section) {
    ref.read(selectedSectionProvider.notifier).select(section);
    ref.read(drawerControllerProvider).hideDrawer();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentUserProvider);
    final isSigningOut = ref.watch(authControllerProvider).isSigningOut;
    final textTheme = Theme.of(context).textTheme;

    return SafeArea(
      child: Padding(
        // Even gutters: the panel opens from the right, so neither edge is the
        // screen edge the way it was when it slid out from the left.
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (user != null) ...[
              UserAvatar(user: user, radius: 30),
              const SizedBox(height: 14),
              Text(
                user.displayName,
                style: textTheme.titleMedium?.copyWith(color: _foreground),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              if (user.email.isNotEmpty || user.isAnonymous) ...[
                const SizedBox(height: 2),
                Text(
                  user.isAnonymous ? 'Reading as a guest' : user.email,
                  style: textTheme.bodyMedium?.copyWith(
                    color: _foreground.withValues(alpha: 0.7),
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
              const SizedBox(height: 18),
              const _TirangaRule(),
              const SizedBox(height: 10),
            ],

            _DrawerItem(
              icon: Icons.home_outlined,
              label: 'Home',
              // Already here — closing the drawer is the whole action.
              onTap: () => ref.read(drawerControllerProvider).hideDrawer(),
            ),
            // These are sections of the home screen rather than destinations
            // of their own, so the menu turns the dial to them and closes —
            // which is why none of them needs a route.
            _DrawerItem(
              icon: Icons.menu_book_outlined,
              label: 'Articles',
              onTap: () => _show(ref, ConstitutionSection.articles),
            ),
            _DrawerItem(
              icon: Icons.history_edu_outlined,
              label: 'Amendments',
              onTap: () => _show(ref, ConstitutionSection.amendments),
            ),
            _DrawerItem(
              icon: Icons.list_alt_outlined,
              label: 'Schedules',
              onTap: () => _show(ref, ConstitutionSection.schedules),
            ),

            _DrawerItem(
              icon: Icons.quiz_outlined,
              label: 'Quiz',
              onTap: () {
                ref.read(drawerControllerProvider).hideDrawer();
                context.push(AppRoute.quiz);
              },
            ),
            _DrawerItem(
              icon: Icons.verified_outlined,
              label: 'About & sources',
              onTap: () {
                ref.read(drawerControllerProvider).hideDrawer();
                context.push(AppRoute.about);
              },
            ),

            const Spacer(),

            // The statement Play requires, kept in the menu rather than over
            // the reading screens. Tapping it opens the full account and the
            // official source links.
            InkWell(
              onTap: () {
                ref.read(drawerControllerProvider).hideDrawer();
                context.push(AppRoute.about);
              },
              child: Padding(
                padding: const EdgeInsets.fromLTRB(4, 8, 4, 12),
                child: Text(
                  '${OfficialSource.disclaimerShort}. Text from '
                  '${OfficialSource.edition}, Legislative Department, '
                  'Government of India. Tap for official sources.',
                  style: textTheme.bodySmall?.copyWith(
                    color: _foreground.withValues(alpha: 0.6),
                    height: 1.4,
                  ),
                ),
              ),
            ),

            // A guest is never offered a sign-out. There is no way back into an
            // anonymous account once it is left, so the row that looks like
            // housekeeping would quietly destroy their whole library. What they
            // are offered instead is the thing that would save it.
            if (user != null && user.isAnonymous)
              _DrawerItem(
                icon: Icons.cloud_upload_outlined,
                label: 'Save my progress',
                onTap: () {
                  ref.read(drawerControllerProvider).hideDrawer();
                  requireAccount(
                    context,
                    ref,
                    title: 'Keep what you have read',
                    reason:
                        'Right now your bookmarks and progress live only on '
                        'this phone. Signing in keeps them if you switch '
                        'devices or reinstall.',
                  );
                },
              )
            else if (user != null)
              _DrawerItem(
                icon: Icons.logout_rounded,
                label: 'Sign out',
                color: AppColors.danger,
                onTap: isSigningOut
                    ? null
                    : () {
                        ref.read(drawerControllerProvider).hideDrawer();
                        confirmSignOut(context, ref);
                      },
              ),
          ],
        ),
      ),
    );
  }
}

/// Saffron, white, green — a 2px rule under the identity block.
class _TirangaRule extends StatelessWidget {
  const _TirangaRule();

  @override
  Widget build(BuildContext context) {
    return const SizedBox(
      height: 2,
      child: Row(
        children: [
          Expanded(child: ColoredBox(color: AppColors.saffronBright)),
          Expanded(child: ColoredBox(color: AppColors.surface)),
          Expanded(child: ColoredBox(color: AppColors.seal)),
        ],
      ),
    );
  }
}

class _DrawerItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color? color;

  /// Null disables the row — used while a sign-out is already in flight.
  final VoidCallback? onTap;

  const _DrawerItem({
    required this.icon,
    required this.label,
    required this.onTap,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    final tint = color ?? AppColors.surface;
    final enabled = onTap != null;

    return ListTile(
      onTap: onTap,
      enabled: enabled,
      contentPadding: const EdgeInsets.symmetric(horizontal: 4),
      visualDensity: VisualDensity.compact,
      horizontalTitleGap: 12,
      iconColor: tint.withValues(alpha: enabled ? 0.85 : 0.4),
      leading: Icon(icon, size: 22),
      title: Text(
        label,
        style: Theme.of(context).textTheme.titleSmall?.copyWith(
          color: tint.withValues(alpha: enabled ? 1 : 0.4),
          fontSize: 15,
        ),
      ),
    );
  }
}

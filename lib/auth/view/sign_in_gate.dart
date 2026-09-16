import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:indian_constitution/providers.dart';
import 'package:indian_constitution/shared/app_colors.dart';
import 'package:indian_constitution/shared/google_sign_in_button.dart';

/// Asks a guest to sign in, at the moment they reach something that needs it.
///
/// **Why a prompt and not a locked door.** Almost nothing in this app needs an
/// account: the text is a bundled asset, and bookmarks, reading progress and XP
/// all work for a guest because a guest still has a real uid. What genuinely
/// needs one is anything involving an *identity* rather than a device — a
/// leaderboard, reading on a second phone, surviving an uninstall. Those are
/// worth asking for, and worth asking for *there*, where the reason is
/// self-evident, rather than at the front door where it is just a toll.
///
/// So the rule this enforces is narrow on purpose. Do not reach for it to gate
/// something that would work perfectly well without an account — every prompt
/// that is not obviously earned makes the next one easier to dismiss.
///
/// Returns true when the reader already has an account, or has just signed in;
/// false when they are still a guest, so the caller can simply do nothing:
///
/// ```dart
/// if (!await requireAccount(context, ref,
///     title: 'Join the leaderboard',
///     reason: 'Leaderboards rank people, so this one needs a name '
///         'rather than a device.')) {
///   return;
/// }
/// ```
Future<bool> requireAccount(
  BuildContext context,
  WidgetRef ref, {
  required String title,
  required String reason,
  String label = 'Continue with Google',
}) async {
  final user = ref.read(currentUserProvider);

  // No session at all is not this function's problem — the router sends that
  // reader to the login screen before any of this is reachable.
  if (user == null) return false;
  if (!user.isAnonymous) return true;

  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    // The prompt can be raised from inside the slide-out drawer, which sits
    // below the page in its own subtree — without this the sheet would be
    // mounted under the scaled-down page and never seen.
    useRootNavigator: true,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (sheetContext) =>
        _SignInSheet(title: title, reason: reason, label: label),
  );

  // Read again rather than trusting a result passed back from the sheet: the
  // sign-in may also have completed after the sheet was dismissed, and Firebase
  // is the only thing that actually knows.
  return ref.read(currentUserProvider)?.isAnonymous == false;
}

class _SignInSheet extends ConsumerWidget {
  final String title;
  final String reason;
  final String label;

  const _SignInSheet({
    required this.title,
    required this.reason,
    required this.label,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textTheme = Theme.of(context).textTheme;
    final isSigningIn = ref.watch(authControllerProvider).isSigningIn;

    // Closes itself the moment the account is real, so the reader is returned
    // to whatever they were trying to do instead of to a sheet that has become
    // pointless. Keyed on identity rather than on the controller's success
    // state, because that is the thing the caller goes on to re-check.
    ref.listen(currentUserProvider, (previous, next) {
      if (next != null && !next.isAnonymous && Navigator.canPop(context)) {
        Navigator.pop(context);
      }
    });

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 20, 24, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                height: 4,
                width: 40,
                decoration: BoxDecoration(
                  color: AppColors.rule,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 20),

            Text(title, style: textTheme.titleMedium),
            const SizedBox(height: 8),
            Text(reason, style: textTheme.bodyMedium),
            const SizedBox(height: 20),

            GoogleSignInButton(
              isLoading: isSigningIn,
              label: label,
              onPressed: () =>
                  ref.read(authControllerProvider.notifier).signInWithGoogle(),
            ),
            const SizedBox(height: 4),

            Center(
              child: TextButton(
                onPressed: isSigningIn ? null : () => Navigator.pop(context),
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.inkMuted,
                ),
                child: const Text('Not now'),
              ),
            ),

            // Said plainly rather than left to be discovered. Someone declining
            // this should know what they are declining, and someone accepting
            // it should know nothing is being taken from them.
            Center(
              child: Text(
                'Everything you have saved so far comes with you.',
                textAlign: TextAlign.center,
                style: textTheme.labelSmall?.copyWith(letterSpacing: 0),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

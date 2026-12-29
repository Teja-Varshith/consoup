import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:indian_constitution/auth/auth_exception.dart';
import 'package:indian_constitution/auth/controller/auth_status.dart';
import 'package:indian_constitution/auth/repository/auth_repository.dart';
import 'package:indian_constitution/shared/analytics.dart';

/// Drives sign-in / sign-out and exposes exactly one piece of state: what the
/// current operation is doing.
///
/// It intentionally does **not** hold the signed-in user — `authStateProvider`
/// does. That is why `build()` is synchronous: the controller has nothing to
/// load, so it starts in [AuthIdle] on the very first frame instead of a
/// spurious loading state that disables the sign-in button.
class AuthController extends Notifier<AuthStatus> {
  @override
  AuthStatus build() => const AuthIdle();

  Future<void> signInWithGoogle() async {
    if (state.isBusy) return;
    // Google is not set up for web, so the preview carries on as a guest.
    if (kIsWeb) return continueAsGuest();

    state = const AuthBusy(AuthOperation.signIn);
    try {
      final result = await ref.read(authRepositoryProvider).signInWithGoogle();

      if (result.outcome != GoogleSignInOutcome.signedIn) {
        ref
            .read(analyticsProvider)
            .guestUpgraded(
              upgraded: result.outcome == GoogleSignInOutcome.guestUpgraded,
            );
      }

      state = AuthSuccess(AuthOperation.signIn, warning: _warningFor(result));
    } on AuthException catch (error) {
      state = error.isCancelled
          ? const AuthCancelled()
          : AuthFailure(AuthOperation.signIn, error);
    } catch (error) {
      state = AuthFailure(
        AuthOperation.signIn,
        AuthException.unknown(cause: error),
      );
    }
  }

  /// Carries on without an account.
  ///
  /// This opens a real, anonymous Firebase session rather than putting the app
  /// into some accountless mode. The reader gets a uid from this moment, so
  /// bookmarks, reading progress and — later — XP and streaks all work exactly
  /// as they do for a signed-in user. The session persists, which is also what
  /// makes this a *choice* the app remembers: on the next launch there is a
  /// user, so the login screen is not asked again.
  ///
  /// Signing in with Google later links to this same account, so nothing earned
  /// as a guest is lost by starting here.
  Future<void> continueAsGuest() async {
    if (state.isBusy) return;

    state = const AuthBusy(AuthOperation.continueAsGuest);
    try {
      await ref.read(authRepositoryProvider).ensureSignedIn();
      state = const AuthSuccess(AuthOperation.continueAsGuest);
    } on AuthException catch (error) {
      state = AuthFailure(AuthOperation.continueAsGuest, error);
    } catch (error) {
      state = AuthFailure(
        AuthOperation.continueAsGuest,
        AuthException.unknown(cause: error),
      );
    }
  }

  Future<void> signOut() async {
    if (state.isBusy) return;

    state = const AuthBusy(AuthOperation.signOut);
    try {
      final clearedGoogleSession = await ref
          .read(authRepositoryProvider)
          .signOut();

      state = AuthSuccess(
        AuthOperation.signOut,
        warning: clearedGoogleSession
            ? null
            : 'Signed out, but your Google session is still cached on this device.',
      );
    } on AuthException catch (error) {
      state = AuthFailure(AuthOperation.signOut, error);
    } catch (error) {
      state = AuthFailure(
        AuthOperation.signOut,
        AuthException.unknown(cause: error),
      );
    }
  }

  /// The one thing about a successful sign-in worth interrupting someone over.
  ///
  /// Both cases are warnings rather than failures — the user is signed in
  /// either way, and neither is worth failing the flow over. Losing guest
  /// progress is listed first because it is the more surprising of the two: the
  /// alternative is letting someone discover an empty library on their own.
  String? _warningFor(SignInResult result) {
    if (result.outcome == GoogleSignInOutcome.guestAbandoned) {
      return 'This Google account already had its own library, so we opened '
          'that one. What you saved as a guest stayed on this device.';
    }
    if (!result.profileSynced) {
      return 'We could not save your profile. Some details may be missing.';
    }
    return null;
  }

  /// Clears a terminal state back to idle once it has been shown to the user.
  void reset() {
    if (state.isBusy) return;
    state = const AuthIdle();
  }
}

import 'package:indian_constitution/auth/auth_exception.dart';

enum AuthOperation {
  signIn,
  signOut,

  /// Opening an anonymous session from the login screen's "continue as guest".
  ///
  /// Kept apart from [signIn] because it is the same mechanism used for a very
  /// different moment: nothing about it should be announced as "signed in", and
  /// the login screen has to be able to tell which of its two buttons is
  /// working.
  continueAsGuest,
}

/// The state of the *current auth operation* — deliberately not the state of
/// *who is signed in*.
///
/// Identity lives in `authStateProvider`, which mirrors Firebase and is the
/// single source of truth for routing. Keeping the two apart is what stops the
/// controller, the router and individual screens from disagreeing about
/// whether the user is logged in.
sealed class AuthStatus {
  const AuthStatus();

  bool get isBusy => this is AuthBusy;

  bool get isSigningIn =>
      this is AuthBusy && (this as AuthBusy).operation == AuthOperation.signIn;

  bool get isSigningOut =>
      this is AuthBusy && (this as AuthBusy).operation == AuthOperation.signOut;

  bool get isContinuingAsGuest =>
      this is AuthBusy &&
      (this as AuthBusy).operation == AuthOperation.continueAsGuest;
}

/// Nothing in flight. Also the state the app starts in — note this is reached
/// synchronously, so the sign-in button is never disabled on first frame.
final class AuthIdle extends AuthStatus {
  const AuthIdle();
}

final class AuthBusy extends AuthStatus {
  final AuthOperation operation;

  const AuthBusy(this.operation);
}

/// The user dismissed the Google sheet. Distinct from both success and
/// failure so the UI can stay quiet instead of shouting about an "error".
final class AuthCancelled extends AuthStatus {
  const AuthCancelled();
}

final class AuthSuccess extends AuthStatus {
  final AuthOperation operation;

  /// Set when the operation completed but something secondary did not, e.g.
  /// the Firestore profile write failed. Surfaced as a warning, not an error.
  final String? warning;

  const AuthSuccess(this.operation, {this.warning});
}

final class AuthFailure extends AuthStatus {
  final AuthOperation operation;
  final AuthException error;

  const AuthFailure(this.operation, this.error);
}

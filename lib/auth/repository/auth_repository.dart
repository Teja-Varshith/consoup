import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:indian_constitution/auth/auth_exception.dart';
import 'package:indian_constitution/user_model.dart';

/// What happened to the guest session when someone signed in with Google.
enum GoogleSignInOutcome {
  /// There was no guest session to carry — a normal sign-in.
  signedIn,

  /// The guest session was upgraded in place. Same uid, so reading progress,
  /// bookmarks and everything else filed under it carried over untouched.
  guestUpgraded,

  /// There was a guest session, but that Google account already had a ConSoup
  /// account of its own. Firebase cannot merge two accounts, so we signed into
  /// the existing one and the guest reading progress stayed behind.
  ///
  /// Rare, and worth telling the user about plainly rather than letting them
  /// discover an empty library.
  guestAbandoned,
}

/// Outcome of a successful sign-in.
///
/// [profileSynced] is false when Firebase auth succeeded but the Firestore
/// profile write did not. The user is legitimately signed in either way, so
/// this is reported as a warning rather than failing the whole flow.
typedef SignInResult = ({
  UserModel user,
  bool profileSynced,
  GoogleSignInOutcome outcome,
});

class AuthRepository {
  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;
  final GoogleSignIn _googleSignIn;

  AuthRepository({
    required FirebaseAuth auth,
    required FirebaseFirestore firestore,
    required GoogleSignIn signIn,
  }) : _auth = auth,
       _firestore = firestore,
       _googleSignIn = signIn;

  Stream<User?> authStateChanges() => _auth.authStateChanges();

  User? get currentUser => _auth.currentUser;

  /// Makes sure there is a session, creating an anonymous one if there is not.
  ///
  /// **Why the app does this at all.** Reading the Constitution behind a
  /// mandatory Google sign-in throws away a large share of first-time openers
  /// for nothing: the text is a bundled asset and needs no account to read. An
  /// anonymous session gives every reader a real `uid` from the first launch,
  /// so bookmarks, progress and — later — XP and streaks all work immediately,
  /// and every repository keeps working unchanged, because none of them ever
  /// needed more than a uid.
  ///
  /// Signing in with Google later *links* to this same account rather than
  /// replacing it, so nothing earned as a guest is lost at the upgrade.
  ///
  /// Throws [AuthException] on failure — this needs the network, and the first
  /// launch on a dead connection has to be able to say so and offer a retry.
  Future<void> ensureSignedIn() async {
    if (_auth.currentUser != null) return;

    try {
      final user = (await _auth.signInAnonymously()).user;
      if (user == null) {
        throw const AuthException(
          code: 'missing-user',
          message: 'Could not start a session. Please try again.',
        );
      }
      await _syncProfile(UserModel.fromFirebaseUser(user), isAnonymous: true);
    } on AuthException {
      rethrow;
    } on FirebaseAuthException catch (error) {
      throw AuthException(
        code: error.code,
        // `operation-not-allowed` here means Anonymous sign-in is switched off
        // in the Firebase console, which is a setup mistake rather than
        // anything the user can act on — but the generic message is still the
        // right thing to show them.
        message: _firebaseMessage(error.code),
        cause: error,
      );
    } catch (error) {
      throw AuthException.unknown(cause: error);
    }
  }

  /// Signs in with Google, upgrading the current guest session where possible.
  ///
  /// Throws [AuthException] for every failure path, including cancellation
  /// (`AuthException.cancelled`) — callers never have to interpret a null.
  Future<SignInResult> signInWithGoogle() async {
    try {
      final googleUser = await _googleSignIn.authenticate();
      final idToken = googleUser.authentication.idToken;

      if (idToken == null) {
        throw const AuthException(
          code: 'missing-google-token',
          message: 'Google sign-in did not return a valid token.',
        );
      }

      final credential = GoogleAuthProvider.credential(idToken: idToken);
      final (:result, :outcome) = await _linkOrSignIn(credential);

      final user = result.user;

      if (user == null) {
        throw const AuthException(
          code: 'missing-user',
          message: 'Sign-in failed. Please try again.',
        );
      }

      final userModel = UserModel.fromFirebaseUser(user);
      final profileSynced = await _syncProfile(userModel);

      return (user: userModel, profileSynced: profileSynced, outcome: outcome);
    } on GoogleSignInException catch (error) {
      throw _mapGoogleException(error);
    } on AuthException {
      rethrow;
    } on FirebaseAuthException catch (error) {
      throw AuthException(
        code: error.code,
        message: _firebaseMessage(error.code),
        cause: error,
      );
    } catch (error) {
      throw AuthException.unknown(cause: error);
    }
  }

  /// Signs out of Firebase first — that is what the router listens to — then
  /// clears the cached Google account so the next sign-in shows the picker.
  ///
  /// Returns false when Firebase sign-out succeeded but clearing the Google
  /// session did not; the user is signed out, but the account may be
  /// reselected silently next time.
  Future<bool> signOut() async {
    try {
      // Bounded so a stalled call cannot leave the controller stuck in a busy
      // state with the button spinning — the symptom that used to force an
      // app restart.
      await _auth.signOut().timeout(const Duration(seconds: 10));
    } catch (error) {
      throw AuthException(
        code: 'sign-out-failed',
        message: 'Could not sign you out. Please try again.',
        cause: error,
      );
    }

    try {
      // Bounded: a hung Google sign-out must not strand the controller in a
      // busy state with the button disabled. The user is already signed out of
      // Firebase by this point, so giving up here is safe.
      await _googleSignIn.signOut().timeout(const Duration(seconds: 5));
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Upgrades a guest session in place where it can, signs in plainly where it
  /// cannot.
  ///
  /// Split out of [signInWithGoogle] because Dart cannot prove a `final` is
  /// assigned exactly once across a `try`/`catch`, and making the two locals
  /// mutable to work around that would lose the guarantee that every path sets
  /// both.
  Future<({UserCredential result, GoogleSignInOutcome outcome})> _linkOrSignIn(
    AuthCredential credential,
  ) async {
    final guest = _auth.currentUser;

    if (guest == null || !guest.isAnonymous) {
      return (
        result: await _auth.signInWithCredential(credential),
        outcome: GoogleSignInOutcome.signedIn,
      );
    }

    // Link rather than sign in, so the uid survives and everything filed under
    // it — progress, bookmarks, XP — comes along.
    try {
      return (
        result: await guest.linkWithCredential(credential),
        outcome: GoogleSignInOutcome.guestUpgraded,
      );
    } on FirebaseAuthException catch (error) {
      // This Google account is already its own ConSoup account. Firebase has no
      // merge, so the choice is to sign into the real account and leave the
      // guest data behind, or to refuse the sign-in entirely. Signing in is the
      // less surprising of the two — the user asked for *this* account — and
      // the caller tells them what happened.
      if (error.code != 'credential-already-in-use' &&
          error.code != 'email-already-in-use') {
        rethrow;
      }
      return (
        result: await _auth.signInWithCredential(credential),
        outcome: GoogleSignInOutcome.guestAbandoned,
      );
    }
  }

  /// Best-effort profile write. Never throws — a failed profile write must not
  /// block a user who is already authenticated.
  Future<bool> _syncProfile(UserModel user, {bool isAnonymous = false}) async {
    try {
      final doc = _firestore.collection('users').doc(user.uid);
      final snapshot = await doc.get();

      await doc.set({
        ...user.toMap(),
        // Flips to false the moment a guest links a Google account, so this is
        // written on every sync rather than only on creation.
        'isAnonymous': isAnonymous,
        // Only stamp createdAt on first write — a blind merge would reset it
        // on every single sign-in.
        if (!snapshot.exists) 'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      return true;
    } on FirebaseException catch (error) {
      // Swallowing this silently made the "some details could not be stored"
      // warning impossible to diagnose. The code is what matters:
      //   permission-denied  -> Firestore rules reject the write
      //   unavailable        -> offline, or no Firestore database provisioned
      //   not-found          -> the database does not exist in this project
      debugPrint(
        'Profile sync failed for ${user.uid}: '
        '[${error.code}] ${error.message}',
      );
      return false;
    } catch (error) {
      debugPrint('Profile sync failed for ${user.uid}: $error');
      return false;
    }
  }

  AuthException _mapGoogleException(GoogleSignInException error) {
    switch (error.code) {
      case GoogleSignInExceptionCode.canceled:
        return AuthException.cancelled(cause: error);
      case GoogleSignInExceptionCode.interrupted:
        return AuthException(
          code: 'interrupted',
          message: 'Sign-in was interrupted. Please try again.',
          cause: error,
        );
      case GoogleSignInExceptionCode.providerConfigurationError:
        return AuthException(
          code: 'provider-configuration-error',
          message: 'Google sign-in is not configured correctly for this app.',
          cause: error,
        );
      case GoogleSignInExceptionCode.uiUnavailable:
        return AuthException(
          code: 'ui-unavailable',
          message: 'Google sign-in is unavailable right now. Please try again.',
          cause: error,
        );
      default:
        return AuthException(
          code: 'google-sign-in-failed',
          message: 'Google sign-in failed. Please try again.',
          cause: error,
        );
    }
  }

  String _firebaseMessage(String code) {
    switch (code) {
      case 'account-exists-with-different-credential':
        return 'An account already exists with a different sign-in method.';
      case 'invalid-credential':
        return 'That sign-in could not be verified. Please try again.';
      case 'network-request-failed':
        return 'Check your internet connection and try again.';
      case 'operation-not-allowed':
        return 'Google sign-in is not enabled for this project.';
      case 'user-disabled':
        return 'This account has been disabled. Contact support for help.';
      case 'too-many-requests':
        return 'Too many attempts. Please wait a moment and try again.';
      default:
        return 'Could not sign you in. Please try again.';
    }
  }
}

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return AuthRepository(
    auth: FirebaseAuth.instance,
    firestore: FirebaseFirestore.instance,
    signIn: GoogleSignIn.instance,
  );
});

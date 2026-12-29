import 'package:awesome_snackbar_content/awesome_snackbar_content.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:indian_constitution/auth/controller/auth_status.dart';
import 'package:indian_constitution/firebase_options.dart';
import 'package:indian_constitution/providers.dart';
import 'package:indian_constitution/routes.dart';
import 'package:indian_constitution/shared/app_colors.dart';
import 'package:indian_constitution/shared/app_theme.dart';

/// Attached to the root [MaterialApp]. Using the root messenger means a message
/// survives navigation — e.g. the "Welcome back" toast raised while the login
/// screen is being replaced by the home screen still shows.
final rootScaffoldMessengerKey = GlobalKey<ScaffoldMessengerState>();

/// Shows an [AwesomeSnackbarContent] on the root messenger.
void showSnackbar(String title, String message, ContentType contentType) {
  // Provider listeners can fire while a frame is being built; showing a
  // snackbar there throws. Defer to the end of the frame instead.
  WidgetsBinding.instance.addPostFrameCallback((_) {
    rootScaffoldMessengerKey.currentState
      ?..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          elevation: 0,
          behavior: SnackBarBehavior.floating,
          backgroundColor: Colors.transparent,
          content: AwesomeSnackbarContent(
            title: title,
            message: message,
            contentType: contentType,
          ),
        ),
      );
  });
}

const googleServerClientId =
    "481000363787-kaorfsng6dph2uijo0liei3ilvem541d.apps.googleusercontent.com";

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    // Google is not set up for web, which is only a preview for now: starting
    // it there throws. The sign-in button opens a guest session instead.
    if (!kIsWeb) {
      await GoogleSignIn.instance.initialize(
        serverClientId: googleServerClientId,
      );
    }
  } catch (error) {
    // Without Firebase there is no app — fail with something readable rather
    // than a red screen from an unhandled exception in main.
    runApp(_StartupFailureApp(error: error));
    return;
  }

  runApp(const ProviderScope(child: IndianConstitutionApp()));
}

class IndianConstitutionApp extends ConsumerWidget {
  const IndianConstitutionApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // All auth feedback is raised here, above the navigator, so a message
    // outlives the screen that triggered it. Individual screens only render
    // state; they never own the messaging.
    ref.listen<AuthStatus>(authControllerProvider, (previous, next) {
      switch (next) {
        case AuthFailure(:final operation, :final error):
          showSnackbar(
            switch (operation) {
              AuthOperation.signIn => 'Sign-in failed',
              AuthOperation.signOut => 'Sign-out failed',
              AuthOperation.continueAsGuest => 'Could not continue',
            },
            error.message,
            ContentType.failure,
          );
        case AuthCancelled():
          showSnackbar(
            'Sign-in cancelled',
            'No problem — try again when you are ready.',
            ContentType.help,
          );
        case AuthSuccess(:final operation, :final warning) when warning != null:
          showSnackbar(
            operation == AuthOperation.signOut ? 'Signed out' : 'Signed in',
            warning,
            ContentType.warning,
          );
        case AuthSuccess(operation: AuthOperation.signIn):
          showSnackbar('Welcome', 'You are signed in.', ContentType.success);
        case AuthSuccess(operation: AuthOperation.signOut):
          showSnackbar('Signed out', 'See you soon.', ContentType.success);
        // Says what carrying on without an account actually costs, once, at the
        // moment the choice is made — rather than letting someone find out when
        // they change phones.
        case AuthSuccess(operation: AuthOperation.continueAsGuest):
          showSnackbar(
            'Reading as a guest',
            'Everything is saved on this device. Sign in any time to keep it.',
            ContentType.help,
          );
        case AuthIdle():
        case AuthBusy():
          break;
      }
    });

    ref.listen<AsyncValue<User?>>(authStateProvider, (previous, next) {
      if (next.hasError) {
        showSnackbar(
          'Connection problem',
          'We could not verify your session. Please check your connection.',
          ContentType.failure,
        );
      }
    });

    return MaterialApp.router(
      title: 'ConSoup',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      themeMode: ThemeMode.light,
      scaffoldMessengerKey: rootScaffoldMessengerKey,
      routerConfig: ref.watch(routerProvider),
    );
  }
}

class _StartupFailureApp extends StatelessWidget {
  final Object error;

  const _StartupFailureApp({required this.error});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      home: Scaffold(
        body: Padding(
          padding: const EdgeInsets.all(28),
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.cloud_off_rounded,
                  size: 44,
                  color: AppColors.danger,
                ),
                const SizedBox(height: 16),
                Text(
                  'Could not start the app',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 8),
                Text(
                  'Sign-in services failed to initialise. Please restart the app.',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                const SizedBox(height: 16),
                Text(
                  '$error',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.labelSmall,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

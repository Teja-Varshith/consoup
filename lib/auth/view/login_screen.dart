import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:indian_constitution/providers.dart';
import 'package:indian_constitution/shared/app_colors.dart';
import 'package:indian_constitution/shared/google_sign_in_button.dart';
import 'package:indian_constitution/shared/neo_pop_button.dart';
import 'package:indian_constitution/shared/word_cloud_bg.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  static const _headlines = [
    'Master the Constitution, one article at a time.',
    'Learn. Understand. Know your rights.',
    'Your complete constitution prep companion.',
    'Articles and amendments, explained simply.',
  ];
  static const _rotation = Duration(seconds: 5);

  int _activeHeadline = 0;
  Timer? _headlineTimer;

  @override
  void initState() {
    super.initState();
    _restartRotation();
  }

  @override
  void dispose() {
    _headlineTimer?.cancel();
    super.dispose();
  }

  void _restartRotation() {
    _headlineTimer?.cancel();
    _headlineTimer = Timer.periodic(_rotation, (_) => _advanceHeadline());
  }

  void _advanceHeadline() {
    if (!mounted) return;
    setState(() => _activeHeadline = (_activeHeadline + 1) % _headlines.length);
  }

  /// Tapping the emblem advances manually — reset the timer so the next
  /// automatic change is not a beat away from the tap.
  void _onEmblemTapped() {
    _advanceHeadline();
    _restartRotation();
  }

  Future<void> _signIn() async {
    HapticFeedback.mediumImpact();
    await ref.read(authControllerProvider.notifier).signInWithGoogle();
  }

  Future<void> _continueAsGuest() async {
    HapticFeedback.selectionClick();
    await ref.read(authControllerProvider.notifier).continueAsGuest();
  }

  @override
  Widget build(BuildContext context) {
    // Feedback (snackbars) is handled once, app-wide, in main.dart. This
    // screen only renders the current state.
    final status = ref.watch(authControllerProvider);
    final isSigningIn = status.isSigningIn;
    final isContinuingAsGuest = status.isContinuingAsGuest;

    // A reader who already has a guest session reached this screen on purpose,
    // to upgrade. Skipping is what got them here, so it is not offered twice.
    final isGuest = ref.watch(currentUserProvider)?.isAnonymous ?? false;

    return PopScope(
      // Leaving mid-flight would strand the Google sheet, or land the router
      // between having a session and not.
      canPop: !status.isBusy,
      child: Scaffold(
        body: DecoratedBox(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [AppColors.paper, AppColors.surfaceSunken],
            ),
          ),
          child: SafeArea(
            bottom: false,
            child: LayoutBuilder(
              builder: (context, constraints) {
                return Stack(
                  children: [
                    Column(
                      children: [
                        const _TirangaRule(),
                        Expanded(child: WordCloudBackground()),
                        ConstrainedBox(
                          // The card takes what it needs and scrolls internally
                          // on short screens, instead of overflowing the way a
                          // percentage-of-height layout does.
                          constraints: BoxConstraints(
                            maxHeight: constraints.maxHeight * 0.72,
                          ),
                          child: _LoginCard(
                            headline: _headlines[_activeHeadline],
                            headlineIndex: _activeHeadline,
                            headlineCount: _headlines.length,
                            isSigningIn: isSigningIn,
                            isContinuingAsGuest: isContinuingAsGuest,
                            onContinueAsGuest: isGuest
                                ? null
                                : _continueAsGuest,
                            onEmblemTap: _onEmblemTapped,
                            onSignIn: _signIn,
                          ),
                        ),
                      ],
                    ),

                    // This screen is no longer a wall: a guest reaches it
                    // deliberately, to upgrade, and has to be able to change
                    // their mind. Only shown when there is somewhere to go
                    // back to — on the rare launch that lands here directly,
                    // popping would leave a blank navigator.
                    if (context.canPop())
                      Positioned(
                        top: 8,
                        left: 4,
                        child: IconButton(
                          icon: const Icon(Icons.close_rounded),
                          color: AppColors.inkMuted,
                          tooltip: 'Not now',
                          // Disabled mid-flight for the same reason PopScope
                          // blocks the gesture: leaving strands the Google flow.
                          onPressed: status.isBusy ? null : context.pop,
                        ),
                      ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

class _LoginCard extends StatelessWidget {
  final String headline;
  final int headlineIndex;
  final int headlineCount;
  final bool isSigningIn;
  final bool isContinuingAsGuest;

  /// Null once this reader already has a guest session — they arrived here from
  /// the drawer to upgrade, and offering to skip again would be nonsense.
  final Future<void> Function()? onContinueAsGuest;

  final VoidCallback onEmblemTap;
  final Future<void> Function() onSignIn;

  const _LoginCard({
    required this.headline,
    required this.headlineIndex,
    required this.headlineCount,
    required this.isSigningIn,
    required this.isContinuingAsGuest,
    required this.onContinueAsGuest,
    required this.onEmblemTap,
    required this.onSignIn,
  });

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final width = MediaQuery.sizeOf(context).width;
    final bottomInset = MediaQuery.viewPaddingOf(context).bottom;

    // Clamped rather than a raw fraction of width, so the headline stays
    // readable on a small phone and does not become a poster on a tablet.
    final headlineSize = math.min(math.max(width * 0.064, 21.0), 30.0);

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        border: const Border(top: BorderSide(color: AppColors.rule)),
        boxShadow: [
          BoxShadow(
            color: AppColors.chakraDeep.withValues(alpha: 0.08),
            blurRadius: 28,
            spreadRadius: 2,
            offset: const Offset(0, -12),
          ),
        ],
      ),
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(24, 28, 24, 18 + bottomInset),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                NeoPopLogoButton(size: 54, onPressed: onEmblemTap),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'Indian Constitution',
                        style: textTheme.titleLarge?.copyWith(
                          color: AppColors.chakra,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'KNOW YOUR RIGHTS',
                        style: textTheme.labelSmall?.copyWith(
                          letterSpacing: 2,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 22),

            _HeadlineCarousel(
              headline: headline,
              fontSize: headlineSize,
              index: headlineIndex,
              count: headlineCount,
            ),
            const SizedBox(height: 14),

            Text(
              'Sign in to save your progress and pick up exactly where you left off.',
              style: textTheme.bodyMedium,
            ),
            const SizedBox(height: 22),

            GoogleSignInButton(isLoading: isSigningIn, onPressed: onSignIn),

            if (onContinueAsGuest != null) ...[
              const SizedBox(height: 6),
              Center(
                child: TextButton(
                  // Disabled while *either* route is in flight, so a second tap
                  // cannot start a guest session on top of a Google sign-in.
                  onPressed: isSigningIn || isContinuingAsGuest
                      ? null
                      : onContinueAsGuest,
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.inkMuted,
                  ),
                  child: isContinuingAsGuest
                      ? const SizedBox(
                          height: 16,
                          width: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Text('Skip — continue as a guest'),
                ),
              ),
            ] else
              const SizedBox(height: 10),

            Center(
              child: Text(
                'By continuing you agree to our Terms and Privacy Policy.',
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

class _HeadlineCarousel extends StatelessWidget {
  final String headline;
  final double fontSize;
  final int index;
  final int count;

  const _HeadlineCarousel({
    required this.headline,
    required this.fontSize,
    required this.index,
    required this.count,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          // Fixed to two lines so the card does not jump as headlines of
          // different lengths swap in.
          height: fontSize * 1.18 * 2,
          width: double.infinity,
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 320),
            switchInCurve: Curves.easeOutCubic,
            switchOutCurve: Curves.easeIn,
            transitionBuilder: (child, animation) => FadeTransition(
              opacity: animation,
              child: SlideTransition(
                position: Tween<Offset>(
                  begin: const Offset(0, 0.22),
                  end: Offset.zero,
                ).animate(animation),
                child: child,
              ),
            ),
            child: Align(
              key: ValueKey(headline),
              alignment: Alignment.topLeft,
              child: Text(
                headline,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontSize: fontSize,
                  height: 1.18,
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: List.generate(count, (i) {
            final isActive = i == index;
            return AnimatedContainer(
              duration: const Duration(milliseconds: 280),
              curve: Curves.easeOut,
              margin: const EdgeInsets.only(right: 6),
              height: 3,
              width: isActive ? 24 : 8,
              decoration: BoxDecoration(
                color: isActive ? AppColors.saffron : AppColors.rule,
                borderRadius: BorderRadius.circular(2),
              ),
            );
          }),
        ),
      ],
    );
  }
}

/// The saffron / white / green rule that anchors the screen to the tiranga.
class _TirangaRule extends StatelessWidget {
  const _TirangaRule();

  @override
  Widget build(BuildContext context) {
    return const SizedBox(
      height: 3,
      child: Row(
        children: [
          Expanded(child: ColoredBox(color: AppColors.saffronBright)),
          Expanded(child: ColoredBox(color: AppColors.rule)),
          Expanded(child: ColoredBox(color: AppColors.seal)),
        ],
      ),
    );
  }
}

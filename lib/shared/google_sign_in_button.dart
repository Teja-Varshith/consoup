import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:indian_constitution/shared/app_colors.dart';
import 'package:neopop/widgets/buttons/neopop_button/neopop_button.dart';

/// The one way into a Google account, wherever it is offered.
///
/// Lives here rather than on the login screen because it is no longer only the
/// login screen's: a guest can be invited to sign in from anywhere a feature
/// needs a real account, and two copies of this button would drift in wording
/// and in what they do while a sign-in is already running.
class GoogleSignInButton extends StatelessWidget {
  final bool isLoading;
  final Future<void> Function() onPressed;

  /// What the button says when it is not busy. The default suits a first
  /// meeting; a prompt raised over a feature can be more specific about what
  /// signing in is *for*.
  final String label;

  const GoogleSignInButton({
    super.key,
    required this.isLoading,
    required this.onPressed,
    this.label = 'Continue with Google',
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: NeoPopButton(
        // Ink-navy face with saffron depth — the document palette, not the
        // black-on-green default.
        color: const Color(0xFFF8FBFE),
        disabledColor: AppColors.surfaceSunken,
        bottomShadowColor: AppColors.chakraDeep,
        rightShadowColor: AppColors.chakraDeep,
        animationDuration: const Duration(milliseconds: 100),
        depth: 3,
        enabled: !isLoading,
        border: Border.all(color: AppColors.chakraDeep),
        onTapDown: () => HapticFeedback.selectionClick(),
        onTapUp: () => unawaited(onPressed()),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (isLoading)
                const SizedBox(
                  height: 20,
                  width: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: AppColors.chakra,
                  ),
                )
              else
                Container(
                  padding: const EdgeInsets.all(4),
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                  ),
                  child: const GoogleMark(size: 16),
                ),
              const SizedBox(width: 12),
              Flexible(
                child: Text(
                  isLoading ? 'Signing you in…' : label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(
                    fontSize: 16,
                    color: AppColors.chakra,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The Google mark, loaded from `assets/images/google_logo.png`.
///
/// The asset is supplied separately (see `assets/images/README.md`). Until it
/// exists, [errorBuilder] renders a neutral monogram — a missing asset must
/// never throw, which is exactly how the old emblem button used to break.
class GoogleMark extends StatelessWidget {
  final double size;

  const GoogleMark({super.key, required this.size});

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      'assets/images/google_logo.png',
      height: size,
      width: size,
      fit: BoxFit.contain,
      errorBuilder: (context, error, stackTrace) => SizedBox.square(
        dimension: size,
        child: FittedBox(
          child: Text(
            'G',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              color: AppColors.chakra,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ),
    );
  }
}

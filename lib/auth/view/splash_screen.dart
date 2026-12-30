import 'package:flutter/material.dart';
import 'package:indian_constitution/shared/app_colors.dart';
import 'package:indian_constitution/shared/brand.dart';
import 'package:indian_constitution/shared/neo_pop_button.dart';

/// Shown while Firebase restores the persisted session.
///
/// This is the state the app used to render the login screen in, which is why
/// already-signed-in users saw a login flash on every cold start. It is a pure
/// wait: whether the reader ends up at home or at the login screen is the
/// router's decision, and opening a session is the login screen's job.
class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [AppColors.paper, AppColors.surfaceSunken],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              const TirangaRule(),
              const Spacer(),
              const NeoPopLogoButton(size: 96),
              const SizedBox(height: 24),
              // The app's own name, not the document's. "Indian Constitution"
              // over a chakra in flag colours reads as an official title, and
              // Play rejected the first submission for looking government-made.
              Text(
                'ConSoup',
                style: textTheme.titleLarge?.copyWith(color: AppColors.chakra),
              ),
              const SizedBox(height: 6),
              Text(
                'KNOW YOUR RIGHTS',
                style: textTheme.labelSmall?.copyWith(
                  letterSpacing: 2.4,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 36),
              const SizedBox(
                height: 22,
                width: 22,
                child: CircularProgressIndicator(strokeWidth: 2.2),
              ),
              const Spacer(),
            ],
          ),
        ),
      ),
    );
  }
}

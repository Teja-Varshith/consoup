import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:indian_constitution/shared/app_colors.dart';
import 'package:indian_constitution/shared/app_theme.dart';
import 'package:indian_constitution/shared/ashoka_chakra.dart';
import 'package:neopop/widgets/buttons/neopop_button/neopop_button.dart';

/// The pieces of the splash, login and home screens that the rest of the app
/// wears too: the tricolour rule, the raised button and the raised card.

/// The saffron / white / green rule that anchors a screen to the tiranga.
class TirangaRule extends StatelessWidget {
  const TirangaRule({super.key});

  @override
  Widget build(BuildContext context) => const SizedBox(
    height: 3,
    width: double.infinity,
    child: Row(
      // Without this the empty colour boxes are no height at all.
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(child: ColoredBox(color: AppColors.saffronBright)),
        Expanded(child: ColoredBox(color: AppColors.rule)),
        Expanded(child: ColoredBox(color: AppColors.seal)),
      ],
    ),
  );
}

/// The one thing to do next, raised like the Google button on the login screen.
class DepthButton extends StatelessWidget {
  final String label;
  final VoidCallback onPressed;

  const DepthButton(this.label, {super.key, required this.onPressed});

  static const _shade = Color(0xFF05101C);

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    onTap: onPressed,
    child: SizedBox(
      width: double.infinity,
      child: NeoPopButton(
        color: AppColors.chakra,
        bottomShadowColor: _shade,
        rightShadowColor: _shade,
        animationDuration: const Duration(milliseconds: 100),
        depth: 3,
        onTapDown: () => HapticFeedback.selectionClick(),
        onTapUp: onPressed,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.labelLarge?.copyWith(
              fontSize: 16,
              color: AppColors.surface,
            ),
          ),
        ),
      ),
    ),
  );
}

/// A card that stands off the page on a hard navy edge. For the few things on
/// a screen that are a way somewhere, never for lists.
class DepthCard extends StatelessWidget {
  final VoidCallback? onTap;
  final EdgeInsetsGeometry padding;
  final Widget child;

  const DepthCard({
    super.key,
    this.onTap,
    this.padding = const EdgeInsets.all(18),
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(14);
    return Container(
      margin: const EdgeInsets.only(right: 3, bottom: 3),
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: const [
          BoxShadow(color: AppColors.chakraDeep, offset: Offset(3, 3)),
        ],
      ),
      child: Material(
        color: AppColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: radius,
          side: const BorderSide(color: AppColors.chakraDeep),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(padding: padding, child: child),
        ),
      ),
    );
  }
}

/// A screen with nothing on it yet: the chakra, faint, and what would be here.
class EmptyState extends StatelessWidget {
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  const EmptyState(this.message, {super.key, this.actionLabel, this.onAction});

  @override
  Widget build(BuildContext context) => Center(
    child: SingleChildScrollView(
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          AshokaChakra(
            size: 64,
            color: AppColors.chakra.withValues(alpha: 0.18),
          ),
          const SizedBox(height: 20),
          Text(
            message,
            textAlign: TextAlign.center,
            style: Theme.of(context).reading.articleBody,
          ),
          if (actionLabel case final label?) ...[
            const SizedBox(height: 24),
            DepthButton(label, onPressed: onAction!),
          ],
        ],
      ),
    ),
  );
}

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:indian_constitution/shared/app_colors.dart';
import 'package:indian_constitution/shared/ashoka_chakra.dart';

/// A neopop-style pressable emblem.
///
/// Previously this rendered `assets/images/Placeio.png`, which does not exist
/// in the project and is not declared in pubspec.yaml — it threw at runtime.
/// The mark is now drawn instead, so there is no asset to ship.
class NeoPopLogoButton extends StatefulWidget {
  final VoidCallback? onPressed;
  final double size;

  const NeoPopLogoButton({super.key, this.onPressed, this.size = 80});

  @override
  State<NeoPopLogoButton> createState() => _NeoPopLogoButtonState();
}

class _NeoPopLogoButtonState extends State<NeoPopLogoButton>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _pressAnimation;

  double get _shadowOffset => widget.size * 0.1;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 80),
      reverseDuration: const Duration(milliseconds: 150),
    );
    _pressAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOut));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _onTapDown(TapDownDetails _) => _controller.forward();

  Future<void> _onTapUp(TapUpDetails _) async {
    HapticFeedback.selectionClick();
    await _controller.reverse();
    if (!mounted) return;
    widget.onPressed?.call();
  }

  void _onTapCancel() => _controller.reverse();

  @override
  Widget build(BuildContext context) {
    final size = widget.size;
    final offset = _shadowOffset;

    return Semantics(
      button: true,
      label: 'Indian Constitution emblem',
      child: GestureDetector(
        onTapDown: _onTapDown,
        onTapUp: _onTapUp,
        onTapCancel: _onTapCancel,
        child: AnimatedBuilder(
          animation: _pressAnimation,
          builder: (context, _) {
            final press = _pressAnimation.value;

            return SizedBox(
              width: size + offset,
              height: size + offset,
              child: Stack(
                children: [
                  // Shadow face — fixed bottom-right, always visible at rest.
                  Positioned(
                    left: offset,
                    top: offset,
                    child: Container(
                      width: size,
                      height: size,
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        color: AppColors.chakra,
                      ),
                    ),
                  ),

                  // Top face — starts at (0,0), slides into the shadow on press.
                  Positioned(
                    left: press * offset,
                    top: press * offset,
                    child: Container(
                      width: size,
                      height: size,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: AppColors.surface,
                        border: Border.all(color: AppColors.rule),
                      ),
                      child: Center(child: AshokaChakra(size: size * 0.68)),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

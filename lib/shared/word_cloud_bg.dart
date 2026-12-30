import 'package:flutter/material.dart';
import 'package:indian_constitution/shared/app_colors.dart';

/// Decorative backdrop for the login screen.
///
/// Composition is three explicit depth tiers — faint, mid, accent — rather
/// than a flat scatter, so the eye lands on the accent words first. Only the
/// accent tier animates, and all of it shares a single [AnimationController].
class WordCloudBackground extends StatefulWidget {
  const WordCloudBackground({super.key});

  @override
  State<WordCloudBackground> createState() => _WordCloudBackgroundState();
}

class _WordCloudBackgroundState extends State<WordCloudBackground>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse;
  late final Animation<double> _opacity;

  /// Foreground: large serif, brand colours, slowly breathing.
  static const _accentWords = [
    _Word('RIGHTS', 0.06, 0.10, 30, -3, AppColors.seal),
    _Word('JUSTICE', 0.52, 0.22, 26, 2, AppColors.saffron),
    _Word('LIBERTY', 0.10, 0.40, 27, -1.5, AppColors.chakra),
    _Word('EQUALITY', 0.46, 0.56, 25, 2.5, AppColors.seal),
    _Word('DEMOCRACY', 0.08, 0.72, 24, -2, AppColors.saffron),
  ];

  /// Middle distance: serif, ink, static.
  static const _midWords = [
    _Word('CONSTITUTION', 0.44, 0.04, 15, 1.5, AppColors.inkSoft),
    _Word('PREAMBLE', 0.06, 0.26, 14, -2, AppColors.inkSoft),
    _Word('ARTICLES', 0.62, 0.40, 15, 2, AppColors.inkSoft),
    _Word('DUTIES', 0.20, 0.54, 13, -2.5, AppColors.inkSoft),
    _Word('AMENDMENTS', 0.30, 0.66, 13, -1, AppColors.inkSoft),
    _Word('PARLIAMENT', 0.58, 0.76, 14, 2, AppColors.inkSoft),
  ];

  /// Far background: small sans, barely there — texture, not content.
  static const _faintWords = [
    _Word('FEDERALISM', 0.70, 0.10, 11, 2, AppColors.inkMuted),
    _Word('POLITY', 0.86, 0.30, 10, 2, AppColors.inkMuted),
    _Word('REPUBLIC', 0.36, 0.34, 10, -2, AppColors.inkMuted),
    _Word('SCHEDULES', 0.04, 0.625, 10, -2, AppColors.inkMuted),
    _Word('JUDICIARY', 0.66, 0.475, 11, 1.5, AppColors.inkMuted),
    _Word('ELECTIONS', 0.26, 0.86, 10, -1.5, AppColors.inkMuted),
    _Word('GOVERNANCE', 0.58, 0.90, 10, 2, AppColors.inkMuted),
    _Word('SOVEREIGN', 0.02, 0.90, 10, -2, AppColors.inkMuted),
  ];

  static const _midOpacity = 0.22;
  static const _faintOpacity = 0.11;

  @override
  void initState() {
    super.initState();
    _pulse = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 3, milliseconds: 200),
    )..repeat(reverse: true);
    _opacity = Tween(
      begin: 0.5,
      end: 0.85,
    ).animate(CurvedAnimation(parent: _pulse, curve: Curves.easeInOut));
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Sized from the actual box, not the screen: the parent decides how much
    // room this gets, and word positions are fractions of that box.
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final height = constraints.maxHeight;

        return ShaderMask(
          // One radial vignette fades every edge at once, so words clipped by
          // the Stack have already faded out before they reach the boundary.
          shaderCallback: (rect) => const RadialGradient(
            center: Alignment(-0.1, -0.1),
            radius: 0.85,
            colors: [Colors.black, Colors.black, Colors.transparent],
            stops: [0.0, 0.52, 1.0],
          ).createShader(rect),
          blendMode: BlendMode.dstIn,
          child: Stack(
            children: [
              Opacity(
                opacity: _faintOpacity,
                child: Stack(
                  children: [
                    for (final w in _faintWords) w.build(width, height),
                  ],
                ),
              ),
              Opacity(
                opacity: _midOpacity,
                child: Stack(
                  children: [
                    for (final w in _midWords)
                      w.build(width, height, serif: true),
                  ],
                ),
              ),
              // One AnimatedBuilder for the whole accent tier, not one per word.
              AnimatedBuilder(
                animation: _opacity,
                builder: (context, _) => Opacity(
                  opacity: _opacity.value,
                  child: Stack(
                    children: [
                      for (final w in _accentWords)
                        w.build(width, height, serif: true),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _Word {
  final String label;
  final double xFrac, yFrac, angleDeg;
  final double size;
  final Color color;

  const _Word(
    this.label,
    this.xFrac,
    this.yFrac,
    this.size,
    this.angleDeg,
    this.color,
  );

  Widget build(double width, double areaH, {bool serif = false}) {
    final style = serif
        ? TextStyle(
            fontFamily: 'Lora',
            fontSize: size,
            fontWeight: FontWeight.w700,
            letterSpacing: 1.4,
            color: color,
          )
        : TextStyle(
            fontFamily: 'Inter',
            fontSize: size,
            fontWeight: FontWeight.w600,
            letterSpacing: 1.8,
            color: color,
          );

    return Positioned(
      left: xFrac * width,
      top: yFrac * areaH,
      child: Transform.rotate(
        angle: angleDeg * 0.0174533,
        alignment: Alignment.centerLeft,
        child: Text(label, style: style),
      ),
    );
  }
}

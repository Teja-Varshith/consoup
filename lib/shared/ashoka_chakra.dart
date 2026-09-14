import 'dart:math' as math;

import 'package:flutter/material.dart';

/// The 24-spoke Ashoka Chakra, drawn rather than shipped as an image asset.
class AshokaChakra extends StatelessWidget {
  final double size;

  /// Defaults to the theme's primary (chakra navy) when omitted.
  final Color? color;

  const AshokaChakra({super.key, this.size = 64, this.color});

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: size,
      child: CustomPaint(
        painter: _ChakraPainter(color ?? Theme.of(context).colorScheme.primary),
      ),
    );
  }
}

class _ChakraPainter extends CustomPainter {
  final Color color;

  const _ChakraPainter(this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = size.shortestSide / 2;

    final rim = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = radius * 0.085
      ..color = color;
    canvas.drawCircle(center, radius * 0.93, rim);

    final hubRadius = radius * 0.13;
    canvas.drawCircle(center, hubRadius, Paint()..color = color);

    final spoke = Paint()
      ..color = color
      ..strokeWidth = radius * 0.05
      ..strokeCap = StrokeCap.round;

    for (var i = 0; i < 24; i++) {
      final angle = i * math.pi / 12;
      final direction = Offset(math.cos(angle), math.sin(angle));
      canvas.drawLine(
        center + direction * hubRadius,
        center + direction * (radius * 0.89),
        spoke,
      );
    }
  }

  @override
  bool shouldRepaint(_ChakraPainter oldDelegate) => oldDelegate.color != color;
}

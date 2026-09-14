import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:indian_constitution/home/model/home_banner.dart';

/// The watermark behind a banner's text.
///
/// Deliberately faint — this is texture, not content. Everything is drawn
/// from the banner's own foreground colour at low opacity, so a backdrop
/// works on any [BannerPalette] without being re-tuned per gradient.
class BannerBackdropPainter extends CustomPainter {
  final BannerBackdrop backdrop;
  final Color color;

  const BannerBackdropPainter({required this.backdrop, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    switch (backdrop) {
      case BannerBackdrop.newsprint:
        _paintNewsprint(canvas, size);
      case BannerBackdrop.rays:
        _paintRays(canvas, size);
      case BannerBackdrop.rings:
        _paintRings(canvas, size);
      case BannerBackdrop.none:
        break;
    }
  }

  /// Columns of ruled type, as if the banner were printed over a newspaper.
  void _paintNewsprint(Canvas canvas, Size size) {
    canvas.save();
    // A few degrees off-square so it reads as a sheet laid under the banner
    // rather than as UI rules.
    canvas.translate(size.width * 0.5, size.height * 0.5);
    canvas.rotate(-0.06);
    canvas.translate(-size.width * 0.5, -size.height * 0.5);

    final paint = Paint()..color = color.withValues(alpha: 0.07);
    const columns = 3;
    final columnWidth = size.width / columns;
    const gutter = 14.0;
    const lineHeight = 11.0;

    for (var column = 0; column < columns; column++) {
      final left = column * columnWidth + gutter;
      final width = columnWidth - gutter * 2;
      var y = -20.0;
      var line = 0;

      while (y < size.height + 20) {
        // A heading every twelfth line, and ragged right edges, so the block
        // reads as text rather than as a grid.
        final isHeading = line % 12 == 0;
        final ragged = 0.72 + 0.28 * ((line * 37) % 11) / 10;
        final lineWidth = isHeading ? width * 0.62 : width * ragged;
        final thickness = isHeading ? 5.0 : 2.4;

        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(left, y, lineWidth, thickness),
            Radius.circular(thickness / 2),
          ),
          paint,
        );

        y += isHeading ? lineHeight + 8 : lineHeight;
        line++;
      }
    }

    canvas.restore();
  }

  /// A sunburst from behind the artwork.
  void _paintRays(Canvas canvas, Size size) {
    final origin = Offset(size.width * 0.74, size.height * 0.12);
    final radius = size.longestSide * 1.6;
    final paint = Paint()..color = color.withValues(alpha: 0.06);

    const rayCount = 22;
    const step = 2 * math.pi / rayCount;
    // Half a step wide, so the lit wedges and the gaps between them are even.
    const spread = step / 2;

    for (var i = 0; i < rayCount; i++) {
      final start = i * step;
      canvas.drawPath(
        Path()
          ..moveTo(origin.dx, origin.dy)
          ..lineTo(
            origin.dx + radius * math.cos(start),
            origin.dy + radius * math.sin(start),
          )
          ..lineTo(
            origin.dx + radius * math.cos(start + spread),
            origin.dy + radius * math.sin(start + spread),
          )
          ..close(),
        paint,
      );
    }
  }

  /// Oversized concentric rings, bleeding off the right edge — the chakra
  /// enlarged past the point of being a logo.
  void _paintRings(Canvas canvas, Size size) {
    final center = Offset(size.width * 0.82, size.height * 0.5);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..color = color.withValues(alpha: 0.09);

    for (var i = 0; i < 5; i++) {
      paint.strokeWidth = i.isEven ? 2 : 8;
      canvas.drawCircle(center, size.height * (0.22 + i * 0.16), paint);
    }
  }

  @override
  bool shouldRepaint(BannerBackdropPainter oldDelegate) =>
      oldDelegate.backdrop != backdrop || oldDelegate.color != color;
}

import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Anel branco da marca Diponto (arcos) — usado na splash com rotação.
class DipontoRingSymbol extends StatelessWidget {
  const DipontoRingSymbol({
    super.key,
    this.size = 88,
    this.color = Colors.white,
    this.strokeWidth = 7,
    this.rotationTurns = 0,
  });

  final double size;
  final Color color;
  final double strokeWidth;
  final double rotationTurns;

  @override
  Widget build(BuildContext context) {
    return Transform.rotate(
      angle: rotationTurns * 2 * math.pi,
      child: CustomPaint(
        size: Size.square(size),
        painter: _DipontoRingPainter(
          color: color,
          strokeWidth: strokeWidth,
        ),
      ),
    );
  }
}

class _DipontoRingPainter extends CustomPainter {
  _DipontoRingPainter({
    required this.color,
    required this.strokeWidth,
  });

  final Color color;
  final double strokeWidth;

  @override
  void paint(Canvas canvas, Size size) {
    final Offset center = Offset(size.width / 2, size.height / 2);
    final double radius = size.width * 0.38;
    final Paint paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    const List<(double start, double sweep)> arcos = [
      (-math.pi / 2, math.pi * 0.55),
      (math.pi * 0.15, math.pi * 0.45),
      (math.pi * 0.75, math.pi * 0.55),
    ];

    for (final (double start, double sweep) in arcos) {
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        start,
        sweep,
        false,
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _DipontoRingPainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.strokeWidth != strokeWidth;
}

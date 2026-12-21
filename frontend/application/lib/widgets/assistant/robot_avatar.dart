import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Friendly robot head drawn in code (no image asset): white helmet,
/// dark visor with glowing eyes and smile, antenna and side "ears".
class RobotAvatar extends StatelessWidget {
  const RobotAvatar({super.key, this.size = 56, this.blink = 0});

  final double size;

  /// 0 = eyes open, 1 = eyes closed (for a blink animation).
  final double blink;

  @override
  Widget build(BuildContext context) => SizedBox.square(
        dimension: size,
        child: CustomPaint(painter: _RobotPainter(blink)),
      );
}

class _RobotPainter extends CustomPainter {
  _RobotPainter(this.blink);

  final double blink;

  static const _helmet = Color(0xFFF4F8FB);
  static const _shade = Color(0xFFC9D8E4);
  static const _visor = Color(0xFF15233A);
  static const _glow = Color(0xFF38E1F5);
  static const _accent = Color(0xFF2F80ED);

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width;
    final c = Offset(s / 2, s * 0.56);

    // Soft glow behind the head.
    canvas.drawCircle(
      c,
      s * 0.48,
      Paint()
        ..shader = RadialGradient(colors: [
          _glow.withValues(alpha: 0.35),
          _glow.withValues(alpha: 0),
        ]).createShader(Rect.fromCircle(center: c, radius: s * 0.5)),
    );

    // Antenna.
    final stem = Paint()
      ..color = _shade
      ..strokeWidth = s * 0.035
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(Offset(s / 2, s * 0.2), Offset(s / 2, s * 0.08), stem);
    canvas.drawCircle(Offset(s / 2, s * 0.075), s * 0.05, Paint()..color = _accent);
    canvas.drawCircle(Offset(s / 2 - s * 0.015, s * 0.062), s * 0.016,
        Paint()..color = Colors.white.withValues(alpha: 0.8));

    // Ears.
    final ear = Paint()..color = _accent;
    for (final dx in [-1, 1]) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
              center: Offset(c.dx + dx * s * 0.38, c.dy), width: s * 0.1, height: s * 0.22),
          Radius.circular(s * 0.05),
        ),
        ear,
      );
    }

    // Helmet.
    final head = Rect.fromCenter(center: c, width: s * 0.74, height: s * 0.66);
    canvas.drawRRect(
      RRect.fromRectAndRadius(head, Radius.circular(s * 0.28)),
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Colors.white, _helmet, _shade],
        ).createShader(head),
    );

    // Visor.
    final visor = Rect.fromCenter(
        center: c.translate(0, s * 0.02), width: s * 0.58, height: s * 0.4);
    canvas.drawRRect(
        RRect.fromRectAndRadius(visor, Radius.circular(s * 0.18)), Paint()..color = _visor);

    // Eyes.
    final eye = Paint()..color = _glow;
    final eyeH = s * 0.1 * (1 - blink.clamp(0.0, 0.9));
    for (final dx in [-1, 1]) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
              center: Offset(c.dx + dx * s * 0.12, c.dy - s * 0.02),
              width: s * 0.09,
              height: eyeH),
          Radius.circular(s * 0.05),
        ),
        eye,
      );
    }

    // Smile.
    canvas.drawArc(
      Rect.fromCenter(center: c.translate(0, s * 0.06), width: s * 0.16, height: s * 0.09),
      0.15 * math.pi,
      0.7 * math.pi,
      false,
      Paint()
        ..color = _glow
        ..style = PaintingStyle.stroke
        ..strokeWidth = s * 0.03
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(_RobotPainter old) => old.blink != blink;
}

import 'package:flutter/material.dart';

import '../../utils/app_colors.dart';

/// Teal band with a soft wave edge, used on the splash, sign in pages and
/// the side menu. With [flip] the wave is drawn upside down, for the
/// bottom of a page.
class TealWave extends StatelessWidget {
  const TealWave({
    super.key,
    required this.height,
    this.flip = false,
    this.child,
  });

  final double height;
  final bool flip;
  final Widget? child;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: height,
    width: double.infinity,
    child: CustomPaint(painter: _TealWavePainter(flip), child: child),
  );
}

class _TealWavePainter extends CustomPainter {
  const _TealWavePainter(this.flip);

  final bool flip;

  Path _wave(Size s, double depth) => Path()
    ..moveTo(0, 0)
    ..lineTo(s.width, 0)
    ..lineTo(s.width, s.height * (0.70 + depth))
    ..cubicTo(
      s.width * 0.72,
      s.height * (1.0 + depth),
      s.width * 0.38,
      s.height * (0.52 + depth),
      0,
      s.height * (0.84 + depth),
    )
    ..close();

  @override
  void paint(Canvas canvas, Size size) {
    if (flip) {
      canvas.translate(0, size.height);
      canvas.scale(1, -1);
    }
    final rect = Offset.zero & size;
    canvas.drawPath(
      _wave(size, 0.10),
      Paint()..color = const Color(0x552BAE9F),
    );
    canvas.drawPath(
      _wave(size, 0),
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppColors.primaryDark,
            AppColors.primary,
            AppColors.primaryLight,
          ],
        ).createShader(rect),
    );
  }

  @override
  bool shouldRepaint(covariant _TealWavePainter old) => old.flip != flip;
}

/// The logo on a white circle, for teal backgrounds.
class LogoCircle extends StatelessWidget {
  const LogoCircle({super.key, this.size = 36});

  final double size;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    padding: EdgeInsets.all(size * 0.1),
    decoration: const BoxDecoration(
      color: Colors.white,
      shape: BoxShape.circle,
    ),
    child: Image.asset('assets/images/logo.png', fit: BoxFit.contain),
  );
}

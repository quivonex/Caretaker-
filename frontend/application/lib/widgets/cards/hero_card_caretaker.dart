import 'package:flutter/material.dart' hide Text;

import '../../l10n/tr_text.dart';
import '../../utils/app_colors.dart';

/// Gradient welcome banner with an optional medical illustration.
class HeroCard extends StatelessWidget {
  const HeroCard({
    super.key,
    required this.chip,
    required this.title,
    required this.message,
    this.useMedicalIllustration = false,
  });

  final String chip;
  final String title;
  final String message;
  final bool useMedicalIllustration;

  @override
  Widget build(BuildContext context) {
    if (useMedicalIllustration) {
      return _MedicalHeroBanner(chip: chip, title: title, message: message);
    }

    // The banner has a fixed height, so system text scaling is limited.
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1,
      child: Container(
        width: double.infinity,
        height: 136,
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [AppColors.primary, AppColors.primaryLight],
          ),
          borderRadius: BorderRadius.circular(24),
          boxShadow: [
            BoxShadow(
              color: AppColors.primary.withValues(alpha: 0.18),
              blurRadius: 16,
              offset: const Offset(0, 7),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(24),
          child: Stack(
            children: [
              Positioned(
                right: -38,
                top: -35,
                child: Container(
                  width: 155,
                  height: 155,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.07),
                    shape: BoxShape.circle,
                  ),
                ),
              ),

              const Positioned(
                right: 92,
                top: 12,
                child: Icon(
                  Icons.auto_awesome,
                  size: 13,
                  color: Color(0xFFCCBB8D),
                ),
              ),

              const Positioned(
                right: 72,
                top: 30,
                child: Icon(
                  Icons.auto_awesome,
                  size: 7,
                  color: Color(0xFFCCBB8D),
                ),
              ),

              const Positioned(
                right: 16,
                top: 20,
                child: Icon(
                  Icons.star_rounded,
                  size: 10,
                  color: Color(0xFFCCBB8D),
                ),
              ),

              const Positioned(
                right: 103,
                top: 65,
                child: Icon(
                  Icons.star_rounded,
                  size: 9,
                  color: Color(0xFFCCBB8D),
                ),
              ),

              const Positioned(
                right: 12,
                top: 73,
                child: Icon(
                  Icons.auto_awesome,
                  size: 8,
                  color: Color(0xFFCCBB8D),
                ),
              ),

              const Positioned(
                right: 17,
                bottom: 17,
                child: Icon(
                  Icons.auto_awesome,
                  size: 10,
                  color: Color(0xFFCCBB8D),
                ),
              ),

              // BOTTOM BOOK
              Positioned(
                right: 5,
                bottom: 3,
                child: SizedBox(
                  width: 112,
                  height: 122,
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      Positioned(
                        left: 13,
                        bottom: 5,
                        child: Transform.rotate(
                          angle: -0.02,
                          child: Container(
                            width: 82,
                            height: 22,
                            decoration: BoxDecoration(
                              color: const Color(0xFFCBB68B),
                              borderRadius: BorderRadius.circular(5),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.12),
                                  blurRadius: 4,
                                  offset: const Offset(0, 3),
                                ),
                              ],
                            ),
                            child: Container(
                              margin: const EdgeInsets.symmetric(vertical: 5),
                              decoration: BoxDecoration(
                                color: const Color(0xFFEEE8D8),
                                borderRadius: BorderRadius.circular(2),
                              ),
                            ),
                          ),
                        ),
                      ),

                      // TOP BOOK
                      Positioned(
                        left: 10,
                        bottom: 26,
                        child: Transform.rotate(
                          angle: 0.018,
                          child: Container(
                            width: 84,
                            height: 23,
                            decoration: BoxDecoration(
                              color: const Color(0xFFCE9792),
                              borderRadius: BorderRadius.circular(5),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.12),
                                  blurRadius: 4,
                                  offset: const Offset(0, 3),
                                ),
                              ],
                            ),
                            child: Container(
                              margin: const EdgeInsets.symmetric(vertical: 5),
                              decoration: BoxDecoration(
                                color: const Color(0xFFF4E9E8),
                                borderRadius: BorderRadius.circular(2),
                              ),
                            ),
                          ),
                        ),
                      ),

                      // GRADUATION CAP
                      Positioned(
                        left: 7,
                        bottom: 36,
                        child: SizedBox(
                          width: 95,
                          height: 78,
                          child: CustomPaint(
                            painter: _ProperGraduationCapPainter(),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              Positioned(
                left: 18,
                top: 15,
                right: 122,
                bottom: 14,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.18),
                        borderRadius: BorderRadius.circular(22),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.favorite_rounded,
                            size: 14,
                            color: Colors.white,
                          ),
                          const SizedBox(width: 5),
                          Flexible(
                            child: Text(
                              chip,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        height: 1.02,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Expanded(
                      child: Text(
                        message,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.93),
                          fontSize: 12,
                          height: 1.25,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ProperGraduationCapPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final capPaint = Paint()
      ..color = const Color(0xFF2C4643)
      ..style = PaintingStyle.fill;

    final cap = Path();

    cap.moveTo(size.width * 0.02, size.height * 0.34);
    cap.lineTo(size.width * 0.50, size.height * 0.02);
    cap.lineTo(size.width * 0.98, size.height * 0.34);
    cap.lineTo(size.width * 0.78, size.height * 0.49);
    cap.lineTo(size.width * 0.78, size.height * 0.65);

    cap.quadraticBezierTo(
      size.width * 0.76,
      size.height * 0.78,
      size.width * 0.50,
      size.height * 0.84,
    );

    cap.quadraticBezierTo(
      size.width * 0.24,
      size.height * 0.78,
      size.width * 0.22,
      size.height * 0.65,
    );

    cap.lineTo(size.width * 0.22, size.height * 0.49);
    cap.close();

    canvas.drawPath(cap, capPaint);

    final highlightPaint = Paint()
      ..color = const Color(0xFF38534F)
      ..style = PaintingStyle.fill;

    final highlight = Path()
      ..moveTo(size.width * 0.50, size.height * 0.09)
      ..lineTo(size.width * 0.87, size.height * 0.34)
      ..lineTo(size.width * 0.50, size.height * 0.57)
      ..close();

    canvas.drawPath(highlight, highlightPaint);

    final tasselPaint = Paint()
      ..color = const Color(0xFFCCBB8D)
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final tassel = Path()
      ..moveTo(size.width * 0.82, size.height * 0.34)
      ..lineTo(size.width * 0.82, size.height * 0.72);

    canvas.drawPath(tassel, tasselPaint);

    final tasselEndPaint = Paint()
      ..color = const Color(0xFFCCBB8D)
      ..style = PaintingStyle.fill;

    canvas.drawCircle(
      Offset(
        size.width * 0.82,
        size.height * 0.75,
      ),
      4,
      tasselEndPaint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) {
    return false;
  }
}

class _MedicalHeroBanner extends StatelessWidget {
  const _MedicalHeroBanner({
    required this.chip,
    required this.title,
    required this.message,
  });

  static const _corners = BorderRadius.all(Radius.circular(24));

  final String chip;
  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    final words = title.trim().split(RegExp(r'\s+'));
    final splitIndex = words.length > 2 ? 2 : 1;
    final firstLine = words.take(splitIndex).join(' ');
    final secondLine = words.skip(splitIndex).join(' ');
    return LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxWidth < 330;
        final illustrationWidth =
        (constraints.maxWidth * 0.52).clamp(0.0, 225.0).toDouble();
        final headline = TextStyle(
          color: Colors.white,
          fontSize: compact ? 23 : 25,
          fontStyle: FontStyle.italic,
          fontWeight: FontWeight.w600,
          height: 1.06,
          letterSpacing: -0.5,
        );

        return Container(
          width: double.infinity,
          constraints: const BoxConstraints(minHeight: 136),
          clipBehavior: Clip.antiAlias,
          decoration: const BoxDecoration(
            borderRadius: _corners,
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF7D609E), Color(0xFF695189), Color(0xFF7A5C9C)],
            ),
            boxShadow: [
              BoxShadow(
                color: Color(0x39755798),
                blurRadius: 15,
                offset: Offset(0, 6),
              ),
            ],
          ),
          foregroundDecoration: BoxDecoration(
            borderRadius: _corners,
            border: Border.all(color: const Color(0xFFEFE8F5), width: 1.3),
          ),
          child: CustomPaint(
            painter: _MedicalHeroPainter(illustrationWidth),
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                17,
                14,
                illustrationWidth * 0.95,
                16,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(30),
                      gradient: const LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [Color(0x42FFFFFF), Color(0x0DFFFFFF)],
                      ),
                      border: Border.all(color: const Color(0xA6FFFFFF)),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.favorite_rounded,
                            color: Colors.white,
                            size: 14,
                          ),
                          const SizedBox(width: 6),
                          Flexible(
                            child: Text(
                              chip.toUpperCase(),
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 1.2,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text.rich(
                    TextSpan(
                      text: firstLine,
                      children: [
                        if (secondLine.isNotEmpty)
                          TextSpan(
                            text: '\n$secondLine',
                            style: TextStyle(fontSize: compact ? 27 : 30),
                          ),
                      ],
                    ),
                    style: headline,
                  ),
                  const SizedBox(height: 7),
                  Text(
                    message,
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: compact ? 13 : 14,
                      fontWeight: FontWeight.w700,
                      height: 1.2,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _MedicalHeroPainter extends CustomPainter {
  const _MedicalHeroPainter(this.illustrationWidth);

  final double illustrationWidth;

  static const _ink = Color(0xFF553F72);
  static const _purple = Color(0xFF8A6CAC);
  static const _lavender = Color(0xFFB7A3CE);
  static const _pearl = Color(0xFFF7F3F9);
  static const _white = Colors.white;

  @override
  void paint(Canvas canvas, Size size) {
    _paintBackground(canvas, size);

    // Fit the painted area between y=14 and y=130.
    final scaleX = illustrationWidth / 184;
    final scaleY = (size.height - 12) / 116;
    final scale = scaleX < scaleY ? scaleX : scaleY;
    canvas.save();
    canvas.translate(
      size.width - illustrationWidth / 2 - 92 * scale,
      size.height / 2 - 72 * scale,
    );
    canvas.scale(scale);
    _paintIllustration(canvas);
    canvas.restore();
  }

  void _paintBackground(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final halo = Rect.fromCenter(
      center: Offset(w * 0.74, h * 0.48),
      width: w * 0.69,
      height: h * 1.75,
    );
    canvas.drawOval(
      halo,
      Paint()
        ..shader = const RadialGradient(
          colors: [Color(0xB8DECEE9), Color(0x519A7DB2), Color(0x009A7DB2)],
          stops: [0, 0.57, 1],
        ).createShader(halo),
    );

    final arc = Path()
      ..moveTo(w * 0.53, h * 0.72)
      ..cubicTo(w * 0.63, -h * 0.18, w * 0.9, -h * 0.05, w, h * 0.45);
    _stroke(canvas, arc, const Color(0x69E2D7ED), 0.9);
  }

  void _paintIllustration(Canvas canvas) {
    _cross(
      canvas, const Offset(18, 32), 12, 4.5, const Color(0xA3E9E1F1),
      outlined: true,
    );
    _cross(
      canvas, const Offset(39, 17), 5, 2, const Color(0x64E9E1F1),
      outlined: true,
    );
    _cross(
      canvas, const Offset(33, 54), 4.5, 1.5, const Color(0x76E9E1F1),
      outlined: true,
    );

    canvas.drawOval(
      const Rect.fromLTWH(38, 116, 133, 12),
      Paint()
        ..color = const Color(0x78483460)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
    );
    _paintLeaves(canvas);
    _paintClipboard(canvas);
    _paintStethoscope(canvas);
    _paintBag(canvas);
  }

  void _paintLeaves(Canvas canvas) {
    final stem = Path()
      ..moveTo(148, 90)
      ..quadraticBezierTo(165, 74, 158, 43);
    _stroke(canvas, stem, const Color(0x80735894), 1.6);
    final leaves = Path()
      ..moveTo(158, 49)
      ..quadraticBezierTo(150, 41, 158, 29)
      ..quadraticBezierTo(166, 44, 158, 49)
      ..moveTo(159, 59)
      ..quadraticBezierTo(149, 58, 145, 48)
      ..quadraticBezierTo(156, 51, 159, 59)
      ..moveTo(161, 61)
      ..quadraticBezierTo(161, 49, 174, 41)
      ..quadraticBezierTo(172, 55, 161, 61)
      ..moveTo(158, 73)
      ..quadraticBezierTo(164, 62, 179, 62)
      ..quadraticBezierTo(171, 73, 158, 73);
    canvas.drawPath(
      leaves,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xF5EEE5F3), Color(0x659F84B9)],
        ).createShader(leaves.getBounds()),
    );
  }

  void _paintClipboard(Canvas canvas) {
    canvas.save();
    canvas.translate(99, 72);
    canvas.rotate(0.11);
    canvas.translate(-99, -72);
    _rounded(canvas, const Rect.fromLTWH(64, 30, 81, 92), 12,
        const [_lavender, _ink]);
    _rounded(canvas, const Rect.fromLTWH(59, 25, 83, 93), 12,
        const [_white, _lavender, _purple]);
    _rounded(canvas, const Rect.fromLTWH(64, 30, 72, 82), 8,
        const [_white, _pearl, Color(0xFFE1D6EA)]);
    _rounded(canvas, const Rect.fromLTWH(92, 15, 20, 21), 10,
        const [Color(0xFFEAE0F1), _purple]);
    _rounded(canvas, const Rect.fromLTWH(85, 25, 34, 10), 4,
        const [_lavender, _ink]);
    _cross(canvas, const Offset(101, 45), 8.5, 2.8, _purple);

    for (var index = 0; index < 3; index++) {
      final y = 60.0 + index * 15;
      _rounded(canvas, Rect.fromLTWH(74, y, 11, 11), 2.5,
          const [_pearl, _lavender]);
      final tick = Path()
        ..moveTo(76, y + 5)
        ..lineTo(78.5, y + 7.5)
        ..lineTo(84, y + 2.3);
      _stroke(canvas, tick, _ink, 1.7);
      _rounded(canvas, Rect.fromLTWH(92, y + 4, 32 - index * 3.0, 3), 1.5,
          const [Color(0xFFA48CBF), _purple]);
    }
    canvas.restore();
  }

  void _paintStethoscope(Canvas canvas) {
    final yoke = Path()
      ..moveTo(40, 82)
      ..cubicTo(36, 84, 42, 94, 48, 100)
      ..cubicTo(57, 109, 67, 104, 68, 94)
      ..cubicTo(70, 87, 67, 76, 61, 77);
    _stroke(canvas, yoke, const Color(0x805E4977), 3.5);
    _stroke(canvas, yoke, const Color(0xFFEFE5F4), 2.1);

    final tube = Path()
      ..moveTo(65, 99)
      ..cubicTo(62, 106, 53, 106, 48, 103)
      ..cubicTo(26, 102, 22, 124, 49, 124)
      ..cubicTo(59, 124, 64, 120, 64, 117);
    _stroke(canvas, tube, const Color(0xAB4A3E60), 5);
    _stroke(canvas, tube, _ink, 3.6);
    _stroke(canvas, tube, const Color(0x7FC9B6DC), 1.1);
    _rounded(canvas, const Rect.fromLTWH(38, 79, 6, 4), 2,
        const [_lavender, _ink]);
    _rounded(canvas, const Rect.fromLTWH(58, 75, 6, 4), 2,
        const [_lavender, _ink]);

    final chestPiece = Path()
      ..addOval(const Rect.fromLTWH(55, 118, 18, 10));
    canvas.drawPath(chestPiece, Paint()..color = _ink);
    canvas.drawOval(
      const Rect.fromLTWH(56, 113, 16, 12),
      Paint()
        ..shader = const LinearGradient(
          colors: [_white, _lavender],
        ).createShader(const Rect.fromLTWH(56, 113, 16, 12)),
    );
    canvas.drawOval(
      const Rect.fromLTWH(59, 115, 10, 6),
      Paint()
        ..color = _purple
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1,
    );
  }

  void _paintBag(Canvas canvas) {
    final handle = Path()
      ..addRRect(RRect.fromRectAndRadius(
        const Rect.fromLTWH(135, 77, 20, 13),
        const Radius.circular(5),
      ));
    _stroke(canvas, handle, _purple, 4);
    _stroke(canvas, handle, _pearl, 2);
    _rounded(canvas, const Rect.fromLTWH(123, 84, 49, 40), 8,
        const [_lavender, _ink]);
    _rounded(canvas, const Rect.fromLTWH(119, 83, 46, 39), 8,
        const [_white, _pearl, Color(0xFFDDD1E7)]);
    _cross(canvas, const Offset(142, 102), 9, 3, _purple);
  }

  void _rounded(
      Canvas canvas,
      Rect rect,
      double radius,
      List<Color> colors,
      ) {
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect, Radius.circular(radius)),
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: colors,
        ).createShader(rect),
    );
  }

  void _stroke(Canvas canvas, Path path, Color color, double width) {
    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = width
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  void _cross(
      Canvas canvas,
      Offset center,
      double arm,
      double inset,
      Color color, {
        bool outlined = false,
      }) {
    final x = center.dx;
    final y = center.dy;
    final cross = Path()
      ..moveTo(x - inset, y - arm)
      ..lineTo(x + inset, y - arm)
      ..lineTo(x + inset, y - inset)
      ..lineTo(x + arm, y - inset)
      ..lineTo(x + arm, y + inset)
      ..lineTo(x + inset, y + inset)
      ..lineTo(x + inset, y + arm)
      ..lineTo(x - inset, y + arm)
      ..lineTo(x - inset, y + inset)
      ..lineTo(x - arm, y + inset)
      ..lineTo(x - arm, y - inset)
      ..lineTo(x - inset, y - inset)
      ..close();
    if (outlined) {
      _stroke(canvas, cross, color, 0.7);
    } else {
      canvas.drawPath(cross, Paint()..color = color);
    }
  }

  @override
  bool shouldRepaint(covariant _MedicalHeroPainter oldDelegate) =>
      oldDelegate.illustrationWidth != illustrationWidth;
}

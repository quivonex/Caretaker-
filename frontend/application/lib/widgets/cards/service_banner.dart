import 'package:flutter/material.dart' hide Text;

import '../../l10n/tr_text.dart';
import '../../utils/app_colors.dart';

enum ServiceBannerArt { tracking, start }

/// Illustrated banner used by the tracking list and Start Service form.
class ServiceBanner extends StatelessWidget {
  const ServiceBanner({
    super.key,
    required this.titlePrefix,
    required this.message,
    required this.artwork,
  });

  final String titlePrefix;
  final String message;
  final ServiceBannerArt artwork;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    // The last word has its own colour.
    final title = tr('$titlePrefix Service');
    final split = title.lastIndexOf(' ') + 1;
    return LayoutBuilder(
      builder: (context, constraints) {
        final artWidth = (constraints.maxWidth * .39).clamp(0.0, 165.0).toDouble();
        return ServiceGlassHero(
          child: Stack(
            children: [
              PositionedDirectional(
                end: 1,
                bottom: 0,
                top: 8,
                width: artWidth,
                child: Padding(
                  padding: const EdgeInsets.only(right: 6, bottom: 6),
                  child: FittedBox(
                    fit: BoxFit.contain,
                    alignment: AlignmentDirectional.bottomEnd,
                    child: CustomPaint(
                      size: const Size(130, 108),
                      painter: _ServiceIllustration(artwork),
                    ),
                  ),
                ),
              ),
              ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 96),
                child: Padding(
                  padding: EdgeInsetsDirectional.fromSTEB(14, 11, artWidth, 11),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text.rich(
                        TextSpan(
                          text: title.substring(0, split),
                          children: [
                            TextSpan(text: title.substring(split), style: const TextStyle(color: Color(0xFFD1C497))),
                          ],
                        ),
                        style: theme.titleMedium?.copyWith(
                          fontSize: 19,
                          color: Colors.white,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(message, style: theme.bodySmall?.copyWith(color: Colors.white)),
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

/// Shared violet surface for the three service headers.
class ServiceGlassHero extends StatelessWidget {
  const ServiceGlassHero({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(18);
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: AppColors.heroShadow,
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: CustomPaint(
          painter: const _ServiceGlassBackground(),
          child: child,
        ),
      ),
    );
  }
}

class _ServiceGlassBackground extends CustomPainter {
  const _ServiceGlassBackground();

  @override
  void paint(Canvas canvas, Size size) {
    final bounds = Offset.zero & size;
    final base = Paint()..shader = const LinearGradient(
      begin: Alignment.bottomLeft,
      end: Alignment.topRight,
      colors: [Color(0xFF32294A), Color(0xFF5C4A7B), Color(0xFF9068A5)],
    ).createShader(bounds);
    canvas.drawRect(bounds, base);

    final wave = Path()
      ..moveTo(0, size.height * .82)
      ..cubicTo(
        size.width * .26, size.height * .60,
        size.width * .41, size.height * 1.12,
        size.width * .68, size.height * .86,
      )
      ..quadraticBezierTo(size.width * .87, size.height * .70, size.width, size.height * .53)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(wave, Paint()..shader = const LinearGradient(
      colors: [Color(0xC0A97FC3), Color(0x15927DC4), Color(0xBBB583C7)],
    ).createShader(bounds));
    canvas.drawRect(bounds, Paint()..shader = const LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      stops: [0, .17, .82, 1],
      colors: [Color(0x60FFFFFF), Color(0x00FFFFFF), Color(0x00FFFFFF), Color(0x578E75BE)],
    ).createShader(bounds));
    canvas.drawRRect(
      RRect.fromRectAndRadius(bounds.deflate(.65), const Radius.circular(17.5)),
      Paint()..color = const Color(0x65E0CBE8)
        ..style = PaintingStyle.stroke..strokeWidth = 1.3,
    );
  }

  @override
  bool shouldRepaint(covariant _ServiceGlassBackground oldDelegate) => false;
}

/// CTA shared by the list and the form. Uses a Material button for focus,
/// keyboard activation and press feedback.
class ServiceStartButton extends StatelessWidget {
  const ServiceStartButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.busy = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(15);
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: radius,
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF8D69A2), Color(0xFF6A5491), Color(0xFF544478)],
        ),
        boxShadow: AppColors.heroShadow,
      ),
      child: FilledButton(
        style: FilledButton.styleFrom(
          minimumSize: const Size.fromHeight(46),
          backgroundColor: Colors.transparent,
          disabledBackgroundColor: const Color(0x26000000),
          foregroundColor: Colors.white,
          side: const BorderSide(color: Color(0xDFFFFFFF)),
          shape: RoundedRectangleBorder(borderRadius: radius),
        ),
        onPressed: busy ? null : onPressed,
        child: busy
            ? const SizedBox.square(
                dimension: 19,
                child: CircularProgressIndicator(
                  color: Colors.white,
                  strokeWidth: 2,
                ),
              )
            : Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.play_arrow_rounded, size: 22),
                  const SizedBox(width: 6),
                  Flexible(child: Text(label, textAlign: TextAlign.center)),
                ],
              ),
      ),
    );
  }
}

class _ServiceIllustration extends CustomPainter {
  const _ServiceIllustration(this.artwork);

  final ServiceBannerArt artwork;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 130, size.height / 108);
    final brush = Paint()..color = const Color(0x20FFFFFF);
    canvas.drawCircle(const Offset(74, 57), 46, brush);
    switch (artwork) {
      case ServiceBannerArt.tracking:
        _drawMap(canvas);
      case ServiceBannerArt.start:
        _drawPhone(canvas);
    }
    canvas.restore();
  }

  void _drawMap(Canvas canvas) {
    final map = Path()
      ..moveTo(9, 91)
      ..lineTo(25, 53)
      ..lineTo(54, 58)
      ..lineTo(80, 49)
      ..lineTo(105, 54)
      ..lineTo(123, 89)
      ..lineTo(92, 85)
      ..lineTo(62, 97)
      ..lineTo(37, 89)
      ..close();
    canvas.drawPath(map, Paint()..color = const Color(0xFFE3DFF0));
    canvas.drawPath(
      map,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5
        ..strokeJoin = StrokeJoin.round,
    );

    final folds = Path()
      ..moveTo(54, 58)
      ..lineTo(62, 96)
      ..moveTo(79, 50)
      ..lineTo(92, 85)
      ..moveTo(20, 69)
      ..lineTo(43, 72)
      ..lineTo(71, 65)
      ..lineTo(112, 67);
    canvas.drawPath(
      folds,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );

    final route = Path()
      ..moveTo(37, 80)
      ..cubicTo(49, 71, 62, 85, 72, 73)
      ..quadraticBezierTo(78, 66, 88, 61);
    canvas.drawPath(
      route,
      Paint()
        ..color = const Color(0xFF806FAA)
        ..strokeWidth = 3
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawCircle(const Offset(37, 80), 6, Paint()..color = Colors.white);
    canvas.drawCircle(
      const Offset(37, 80),
      4,
      Paint()..color = const Color(0xFF518B83),
    );

    final pin = Path()
      ..moveTo(88, 63)
      ..cubicTo(84, 56, 72, 43, 72, 33)
      ..cubicTo(72, 12, 104, 12, 104, 33)
      ..cubicTo(104, 43, 92, 56, 88, 63)
      ..close();
    canvas.drawPath(pin, Paint()..color = const Color(0xFFCD9291));
    canvas.drawCircle(const Offset(88, 33), 6, Paint()..color = Colors.white);
  }

  void _drawPhone(Canvas canvas) {
    canvas.save();
    canvas.translate(77, 55);
    canvas.rotate(0.19);

    final shell = RRect.fromRectAndRadius(
      const Rect.fromLTWH(-27, -44, 54, 88),
      const Radius.circular(12),
    );
    canvas.drawRRect(
      shell.shift(const Offset(4, 5)),
      Paint()..color = const Color(0x694F3F6E),
    );
    canvas.drawRRect(shell, Paint()..color = const Color(0xFFDCD2EB));
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(-23, -40, 46, 80),
        const Radius.circular(9),
      ),
      Paint()..color = Colors.white,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(-9, -38, 18, 4),
        const Radius.circular(2),
      ),
      Paint()..color = const Color(0xFFAF9FCA),
    );

    final button = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFF81B6AF), Color(0xFF3C776F)],
      ).createShader(const Rect.fromLTWH(-17, -17, 34, 34));
    canvas.drawCircle(Offset.zero, 17, button);
    final play = Path()
      ..moveTo(-4, -7)
      ..lineTo(8, 0)
      ..lineTo(-4, 7)
      ..close();
    canvas.drawPath(play, Paint()..color = Colors.white);
    canvas.restore();

    final shine = Paint()
      ..color = const Color(0xEFFFFFFF)
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 2.5;
    canvas.drawLine(const Offset(34, 38), const Offset(26, 35), shine);
    canvas.drawLine(const Offset(41, 30), const Offset(36, 24), shine);
    canvas.drawLine(const Offset(47, 25), const Offset(45, 18), shine);
  }

  @override
  bool shouldRepaint(covariant _ServiceIllustration oldDelegate) =>
      oldDelegate.artwork != artwork;
}

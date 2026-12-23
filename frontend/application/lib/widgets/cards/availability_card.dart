import 'package:flutter/material.dart' hide Text;

import '../../l10n/tr_text.dart';
import '../../utils/app_colors.dart';
import '../../utils/helpers.dart';

class AvailabilityBanner extends StatelessWidget {
  const AvailabilityBanner({
    super.key,
    required this.title,
    required this.subtitle,
    this.slotAvailable,
    this.showClock = true,
    this.showLeaves = false,
  });

  final String title;
  final String subtitle;
  final bool? slotAvailable;
  final bool showClock;
  final bool showLeaves;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    final status = slotAvailable;
    final details = status != null;
    final calendar = AvailabilityCalendar(
      size: details ? 83 : 100,
      showClock: !details && showClock,
      showLeaves: !details && showLeaves,
    );
    final text = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: theme.titleLarge?.copyWith(
            color: Colors.white,
            fontWeight: FontWeight.w800,
            fontSize: details ? 25 : 21,
          ),
        ),
        const SizedBox(height: 5),
        Row(
          children: [
            if (details) ...[
              const Icon(Icons.schedule_rounded, size: 19, color: Colors.white),
              const SizedBox(width: 7),
            ],
            Expanded(
              child: Text(
                subtitle,
                style: theme.bodyMedium?.copyWith(
                  color: const Color(0xFFF4F0F8),
                  fontSize: details ? 16 : 12,
                  fontWeight: details ? FontWeight.w700 : FontWeight.w400,
                ),
              ),
            ),
          ],
        ),
        if (status != null) ...[
          const SizedBox(height: 8),
          AvailabilityStatus(available: status),
        ],
      ],
    );

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFDAD0E6)),
        boxShadow: const [
          BoxShadow(color: Color(0x3D7A629C), blurRadius: 17, offset: Offset(0, 7)),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(19),
        child: CustomPaint(
          painter: _AvailabilityWave(details: details),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(15, 11, 11, 18),
            child: LayoutBuilder(
              builder: (context, constraints) {
                if (constraints.maxWidth < 235 ||
                    MediaQuery.textScalerOf(context).scale(16) > 23) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      calendar,
                      const SizedBox(height: 7),
                      text,
                    ],
                  );
                }
                return Row(
                  children: [
                    if (details) ...[
                      calendar,
                      const SizedBox(width: 12),
                      const SizedBox(
                        width: 1,
                        height: 71,
                        child: ColoredBox(color: Color(0x66FFFFFF)),
                      ),
                      const SizedBox(width: 12),
                    ],
                    Expanded(child: text),
                    if (!details) ...[
                      const SizedBox(width: 8),
                      calendar,
                    ],
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

class _AvailabilityWave extends CustomPainter {
  const _AvailabilityWave({required this.details});

  final bool details;

  @override
  void paint(Canvas canvas, Size size) {
    final bounds = Offset.zero & size;
    final w = size.width;
    final h = size.height;
    canvas.drawRect(
      bounds,
      Paint()..shader = const LinearGradient(
        begin: Alignment.bottomLeft,
        end: Alignment.topRight,
        stops: [0, .64, 1],
        colors: [Color(0xFF4B3D65), Color(0xFF644D7D), Color(0xFF9A78B2)],
      ).createShader(bounds),
    );

    final topLight = Path()
      ..moveTo(0, h * .31)
      ..cubicTo(w * .23, h * .14, w * .67, h * .62, w * .91, 0)
      ..lineTo(0, 0)
      ..close();
    canvas.drawPath(
      topLight,
      Paint()..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.center,
        colors: [Color(0xAAAA8FC4), Color(0x06AF9AD2)],
      ).createShader(bounds),
    );
    final diagonal = Path()
      ..moveTo(w * .39, h)
      ..quadraticBezierTo(w * .83, h * .65, w, h * .25)
      ..lineTo(w, h)
      ..close();
    canvas.drawPath(diagonal, Paint()..color = const Color(0x20B89DCE));

    final wave = Path()..moveTo(0, h - 5);
    if (details) {
      wave.cubicTo(w * .33, h - 45, w * .57, h + 27, w, h - 37);
    } else {
      wave.cubicTo(w * .29, h - 44, w * .59, h + 27, w, h - 27);
    }
    final fill = Path.from(wave)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(fill, Paint()..shader = const LinearGradient(
      colors: [Color(0xFFD5C9E1), Color(0xFFF4F0F8), Color(0xFFDBCEE4)],
    ).createShader(bounds));
    canvas.drawPath(
      wave,
      Paint()
        ..shader = const LinearGradient(
          colors: [Color(0xFFE2D8BF), Color(0xFFC3A682), Color(0xFFE9E3CD), Color(0xFFD2B89C)],
        ).createShader(bounds)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5,
    );
  }

  @override
  bool shouldRepaint(covariant _AvailabilityWave oldDelegate) =>
      details != oldDelegate.details;
}

/// Calendar artwork drawn at the current device resolution.
class AvailabilityCalendar extends StatelessWidget {
  const AvailabilityCalendar({
    super.key,
    this.size = 54,
    this.showClock = false,
    this.showLeaves = false,
  });

  final double size;
  final bool showClock;
  final bool showLeaves;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: SizedBox.square(
      dimension: size,
      child: CustomPaint(
        painter: _AvailabilityCalendarPainter(showClock: showClock, showLeaves: showLeaves),
      ),
    ),
  );
}

class _AvailabilityCalendarPainter extends CustomPainter {
  const _AvailabilityCalendarPainter({required this.showClock, required this.showLeaves});

  final bool showClock;
  final bool showLeaves;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 100, size.height / 100);
    if (showLeaves) {
      final leaf = Paint()..color = const Color(0xFF9AAF91);
      for (var i = 0; i < 3; i++) {
        canvas.save();
        canvas.translate(14.0 + i * 4, 61.0 - i * 9);
        canvas.rotate(-.65 + i * .15);
        canvas.drawOval(const Rect.fromLTWH(-6, -14, 12, 23), leaf);
        canvas.restore();
      }
    }

    canvas.save();
    if (showClock) {
      canvas.translate(2, -5);
      canvas.rotate(.12);
    }
    const bounds = Rect.fromLTWH(10, 20, 75, 65);
    final shape = RRect.fromRectAndRadius(bounds, const Radius.circular(12));
    canvas.drawShadow(Path()..addRRect(shape), const Color(0xDE2A213B), 7, true);
    canvas.drawRRect(shape.shift(const Offset(2, 4)), Paint()..color = const Color(0xFFA88FBF));
    canvas.drawRRect(shape, Paint()..shader = const LinearGradient(
      begin: Alignment.topLeft, end: Alignment.bottomRight,
      colors: [Color(0xFFFFFFFF), Color(0xFFE0D5EA)],
    ).createShader(bounds));
    canvas.drawRRect(
      RRect.fromRectAndCorners(
        const Rect.fromLTWH(10, 20, 75, 24),
        topLeft: const Radius.circular(12),
        topRight: const Radius.circular(12),
      ),
      Paint()..shader = const LinearGradient(
        begin: Alignment.topCenter, end: Alignment.bottomCenter,
        colors: [Color(0xFFDCC6E5), Color(0xFF8C68A5), Color(0xFF7D6395)],
      ).createShader(const Rect.fromLTWH(10, 20, 75, 24)),
    );
    for (final center in [27.0, 48.0, 69.0]) {
      canvas.drawCircle(Offset(center, 34), 4.5, Paint()..color = const Color(0xFF5F4671));
      final loop = Rect.fromLTWH(center - 5, 11, 10, 24);
      canvas.drawArc(
        loop, 1.5, 4.9, false,
        Paint()
          ..shader = const LinearGradient(
            colors: [Color(0xFFE9E4CF), Color(0xFFC2A786), Color(0xFFDBCDAF)],
          ).createShader(loop)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 4.3
          ..strokeCap = StrokeCap.round,
      );
    }
    for (final y in [50.0, 63.0]) {
      for (final x in [19.0, 38.0, 57.0]) {
        final cell = Rect.fromLTWH(x, y, 14, 10);
        canvas.drawRRect(RRect.fromRectAndRadius(cell, const Radius.circular(3)),
          Paint()..shader = const LinearGradient(
            colors: [Color(0xFFE9E1F1), Color(0xFFC1AAD1)],
          ).createShader(cell));
      }
    }
    final tick = Path()..moveTo(56, 66)..lineTo(62, 71)..lineTo(73, 59);
    canvas.drawPath(
      tick,
      Paint()
        ..color = const Color(0xFF6D5486)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
    canvas.restore();

    if (showClock) {
      const center = Offset(76, 73);
      final bounds = Rect.fromCircle(center: center, radius: 21);
      canvas.drawShadow(Path()..addOval(bounds), const Color(0xC3322743), 4, true);
      canvas.drawCircle(center, 21, Paint()..shader = const LinearGradient(
        begin: Alignment.topLeft, end: Alignment.bottomRight,
        colors: [Color(0xFFEBE7D4), Color(0xFFD1BC99), Color(0xFF9C7E67)],
      ).createShader(bounds));
      canvas.drawCircle(center, 16, Paint()..color = const Color(0xFFFDFBFD));
      final hands = Path()..moveTo(76, 64)..lineTo(76, 73)..lineTo(82, 77);
      canvas.drawPath(
        hands,
        Paint()
          ..color = const Color(0xFF7C6792)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.3
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      );
      canvas.drawCircle(center, 2, Paint()..color = const Color(0xFF7C6792));
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _AvailabilityCalendarPainter oldDelegate) =>
      showClock != oldDelegate.showClock || showLeaves != oldDelegate.showLeaves;
}

/// Low-contrast wave behind the schedule content and controls.
class AvailabilityBackdrop extends StatelessWidget {
  const AvailabilityBackdrop({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      const IgnorePointer(child: CustomPaint(painter: _AvailabilityBackdropPainter())),
      child,
    ],
  );
}

class _AvailabilityBackdropPainter extends CustomPainter {
  const _AvailabilityBackdropPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final wave = Path()
      ..moveTo(0, h - 71)
      ..cubicTo(w * .28, h - 45, w * .46, h + 7, w * .70, h - 26)
      ..quadraticBezierTo(w * .91, h - 52, w, h - 36)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(wave, Paint()..shader = const LinearGradient(
      colors: [Color(0xFFDED4EA), Color(0xFFF1ECF7), Color(0xFFCAB9DB)],
    ).createShader(Offset.zero & size));
  }

  @override
  bool shouldRepaint(covariant _AvailabilityBackdropPainter oldDelegate) => false;
}

class AvailabilityStatus extends StatelessWidget {
  const AvailabilityStatus({super.key, required this.available});

  final bool available;

  @override
  Widget build(BuildContext context) {
    final tone = available ? const Color(0xFF31514D) : const Color(0xFF80535B);
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        color: available ? AppColors.successBg : AppColors.dangerBg,
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(available ? Icons.check_rounded : Icons.close_rounded, size: 15, color: tone),
            const SizedBox(width: 4),
            Flexible(
              child: Text(
                available ? 'Available' : 'Unavailable',
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: tone,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class AvailabilityButton extends StatelessWidget {
  const AvailabilityButton({
    super.key,
    required this.label,
    required this.icon,
    required this.onPressed,
  });

  final String label;
  final IconData icon;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(14);
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: radius,
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF947AAC), Color(0xFF59456E)],
        ),
        boxShadow: AppColors.heroShadow,
      ),
      child: FilledButton.icon(
        style: FilledButton.styleFrom(
          foregroundColor: Colors.white,
          backgroundColor: Colors.transparent,
          disabledBackgroundColor: const Color(0x33000000),
          disabledForegroundColor: Colors.white70,
          minimumSize: const Size(0, 48),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          shape: RoundedRectangleBorder(borderRadius: radius),
          side: const BorderSide(color: Color(0xFFD5C2A0)),
        ),
        onPressed: onPressed,
        icon: Icon(icon, size: 19),
        label: Text(label, textAlign: TextAlign.center),
      ),
    );
  }
}

String availabilityTimeRange(String start, String end) =>
    '${Fmt.text(Fmt.time(start))} – ${Fmt.text(Fmt.time(end))}';

/// Displays same-day duration for API times in HH:mm[:ss] format.
String? availabilityDuration(String? start, String? end) {
  int? minutes(String? value) {
    final parts = value?.split(':');
    if (parts == null || parts.length < 2) return null;
    final hour = int.tryParse(parts[0]);
    final minute = int.tryParse(parts[1]);
    if (hour == null || minute == null || hour < 0 || hour > 23 ||
        minute < 0 || minute > 59) {
      return null;
    }
    return hour * 60 + minute;
  }

  final first = minutes(start);
  final last = minutes(end);
  if (first == null || last == null || last <= first) return null;
  final total = last - first;
  final hours = total ~/ 60;
  final remaining = total % 60;
  return [
    if (hours > 0) '$hours ${hours == 1 ? 'hour' : 'hours'}',
    if (remaining > 0) '$remaining min',
  ].join(' ');
}

void showAvailabilitySuccess(ScaffoldMessengerState messenger, String message) {
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: Colors.transparent,
        elevation: 0,
        padding: EdgeInsets.zero,
        duration: const Duration(seconds: 3),
        content: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            gradient: const LinearGradient(
              colors: [Colors.white, Color(0xFFF5FAF7)],
            ),
            boxShadow: const [
              BoxShadow(color: Color(0x252D4744), blurRadius: 12, offset: Offset(0, 5)),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: DecoratedBox(
              decoration: const BoxDecoration(
                border: BorderDirectional(
                  start: BorderSide(color: Color(0xFF4B7F60), width: 4),
                ),
              ),
              child: Padding(
                padding: const EdgeInsetsDirectional.fromSTEB(10, 10, 12, 10),
                child: Row(
                  children: [
                    TweenAnimationBuilder<double>(
                      tween: Tween<double>(begin: .75, end: 1),
                      duration: const Duration(milliseconds: 220),
                      curve: Curves.easeOutBack,
                      builder: (context, scale, child) => Transform.scale(
                        scale: MediaQuery.disableAnimationsOf(context) ? 1 : scale,
                        child: child,
                      ),
                      child: Container(
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: const LinearGradient(
                            colors: [Color(0xFF78AF8C), Color(0xFF3B6B4E)],
                          ),
                          border: Border.all(color: const Color(0xFFDBEAE1), width: 5),
                        ),
                        child: const Icon(Icons.check_rounded, color: Colors.white, size: 19),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        message,
                        style: const TextStyle(color: AppColors.text, fontWeight: FontWeight.w800),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
}

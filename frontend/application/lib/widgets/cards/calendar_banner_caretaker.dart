import 'package:flutter/material.dart' hide Text;

import '../../l10n/tr_text.dart';
import '../../utils/app_colors.dart';

/// White banner with a calendar illustration and an "Open" pill.
class CalendarBanner extends StatelessWidget {
  const CalendarBanner({
    super.key,
    required this.title,
    required this.message,
    this.onTap,
  });

  final String title;
  final String message;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: const Color(0xFFE6E1EE)),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.07),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(22),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                const SizedBox(
                  width: 76,
                  height: 76,
                  child: CustomPaint(painter: _LiveCalendarPainter()),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                            color: AppColors.text,
                            fontSize: 15,
                            fontWeight: FontWeight.w800),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        message,
                        style: const TextStyle(
                            color: AppColors.textMuted,
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                            height: 1.35),
                      ),
                    ],
                  ),
                ),
                if (onTap != null) ...[
                  const SizedBox(width: 8),
                  Container(
                    constraints: const BoxConstraints(minHeight: 44),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 11, vertical: 10),
                    decoration: BoxDecoration(
                      color: const Color(0xFFEFECF5),
                      borderRadius: BorderRadius.circular(30),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text('Open',
                            style: TextStyle(
                                color: AppColors.primaryDark,
                                fontSize: 12,
                                fontWeight: FontWeight.w700)),
                        SizedBox(width: 4),
                        Icon(Icons.arrow_forward_rounded,
                            color: AppColors.primaryDark, size: 16),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// Calendar illustration drawn without image assets.
class _LiveCalendarPainter extends CustomPainter {
  const _LiveCalendarPainter();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 90, size.height / 90);
    final paint = Paint()..isAntiAlias = true;

    void circle(double x, double y, double radius, Color color) {
      canvas.drawCircle(Offset(x, y), radius, paint..color = color);
    }

    void roundedRect(double x, double y, double w, double h, double r, Color color) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(Rect.fromLTWH(x, y, w, h), Radius.circular(r)),
        paint..color = color,
      );
    }

    circle(44, 45, 41, const Color(0xFFF1EEF6));
    roundedRect(12, 19, 61, 57, 12, const Color(0xFF2BAE9F));
    roundedRect(17, 34, 51, 37, 5, Colors.white);

    final ringPaint = Paint()
      ..color = const Color(0xFF0D726A)
      ..strokeWidth = 6
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(const Offset(27, 13), const Offset(27, 25), ringPaint);
    canvas.drawLine(const Offset(57, 13), const Offset(57, 25), ringPaint);

    for (final x in <double>[25, 39, 53]) {
      for (final y in <double>[42, 55]) {
        roundedRect(x, y, 9, 8, 2, const Color(0xFFD3CAE3));
      }
    }

    circle(68, 67, 18.5, Colors.white);
    circle(68, 67, 15.5, const Color(0xFF0D726A));
    final play = Path()
      ..moveTo(63, 59)
      ..lineTo(76, 67)
      ..lineTo(63, 75)
      ..close();
    canvas.drawPath(play, paint..color = Colors.white);

    final sparklePaint = Paint()
      ..color = const Color(0xFFB6A377)
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(const Offset(76, 9), const Offset(76, 19), sparklePaint);
    canvas.drawLine(const Offset(71, 14), const Offset(81, 14), sparklePaint);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

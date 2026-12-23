import 'package:flutter/material.dart' hide Text;

import '../../l10n/tr_text.dart';
import '../../utils/app_colors.dart';

/// Premium dual tone calendar banner.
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
        borderRadius: BorderRadius.circular(18),

        // Premium bottom elevation
        gradient: const LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: [
            Color(0xFF659790),
            Color(0xFFA5C5C1),
            Color(0xFF33776F),
          ],
        ),

        // Premium shadow
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(
              alpha: 0.22,
            ),
            blurRadius: 16,
            spreadRadius: 1,
            offset: const Offset(0, 6),
          ),
          BoxShadow(
            color: AppColors.primaryDark.withValues(
              alpha: 0.07,
            ),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),

      padding: const EdgeInsets.only(
        bottom: 4,
      ),

      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        clipBehavior: Clip.antiAlias,

        child: Ink(
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.centerLeft,
              end: Alignment.centerRight,
              colors: [
                Colors.white,
                Color(0xFFEDF6F5),
                Color(0xFFE2EBEA),
              ],
            ),

            borderRadius: BorderRadius.circular(18),

            border: Border.all(
              color: const Color(0xFF9ABDB8),
              width: 1.3,
            ),
          ),

          child: CustomPaint(
            painter: const _DualTonePainter(),

            child: InkWell(
              onTap: onTap,

              borderRadius: BorderRadius.circular(18),

              splashColor: AppColors.primary.withValues(
                alpha: 0.10,
              ),

              highlightColor: AppColors.primary.withValues(
                alpha: 0.05,
              ),

              child: Container(
                constraints: const BoxConstraints(
                  minHeight: 90,
                ),

                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),

                child: Row(
                  children: [
                    // =====================================
                    // PREMIUM GRADIENT CALENDAR ICON
                    // =====================================

                    Container(
                      width: 52,
                      height: 52,

                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            Color(0xFF478179),
                            Color(0xFF0D726A),
                            Color(0xFF0A4F49),
                          ],
                        ),

                        borderRadius: BorderRadius.circular(14),

                        border: Border.all(
                          color: Colors.white.withValues(
                            alpha: 0.65,
                          ),
                          width: 1.2,
                        ),

                        boxShadow: [
                          BoxShadow(
                            color: AppColors.primary.withValues(
                              alpha: 0.30,
                            ),
                            blurRadius: 10,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),

                      padding: const EdgeInsets.all(8),

                      child: const CustomPaint(
                        painter: _LiveCalendarPainter(),
                      ),
                    ),

                    const SizedBox(width: 12),

                    // =====================================
                    // DYNAMIC TITLE AND MESSAGE
                    // =====================================

                    Expanded(
                      child: Column(
                        crossAxisAlignment:
                        CrossAxisAlignment.start,

                        mainAxisSize: MainAxisSize.min,

                        children: [
                          Text(
                            title,
                            style: const TextStyle(
                              color: AppColors.text,
                              fontSize: 14,
                              fontWeight: FontWeight.w800,
                              height: 1.25,
                              letterSpacing: -0.2,
                            ),
                          ),

                          const SizedBox(height: 5),

                          Text(
                            message,
                            style: const TextStyle(
                              color: AppColors.textMuted,
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                              height: 1.35,
                            ),
                          ),
                        ],
                      ),
                    ),

                    // =====================================
                    // PREMIUM GRADIENT ACTION BUTTON
                    // =====================================

                    if (onTap != null) ...[
                      const SizedBox(width: 12),

                      Tooltip(
                        message: tr('Open'),

                        child: Container(
                          width: 44,
                          height: 44,

                          decoration: BoxDecoration(
                            shape: BoxShape.circle,

                            gradient: const LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: [
                                Color(0xFF347870),
                                Color(0xFF0D726A),
                                Color(0xFF0A4F49),
                              ],
                            ),

                            border: Border.all(
                              color: Colors.white.withValues(
                                alpha: 0.65,
                              ),
                              width: 1.5,
                            ),

                            boxShadow: [
                              BoxShadow(
                                color: AppColors.primary
                                    .withValues(alpha: 0.35),
                                blurRadius: 12,
                                spreadRadius: 1,
                                offset: const Offset(0, 5),
                              ),
                            ],
                          ),

                          child: const Icon(
                            Icons.arrow_forward_rounded,
                            color: Colors.white,
                            size: 23,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// =====================================================
// PREMIUM DUAL TONE CURVED BACKGROUND
// =====================================================

class _DualTonePainter extends CustomPainter {
  const _DualTonePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;

    // Smooth lavender curved panel
    final panelPaint = Paint()
      ..isAntiAlias = true
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          Color(0xFFDAE6E4),
          Color(0xFFBBD3D0),
          Color(0xFF8CB3AE),
        ],
      ).createShader(rect);

    final panelPath = Path()
      ..moveTo(size.width * 0.81, 0)
      ..lineTo(size.width, 0)
      ..lineTo(size.width, size.height)
      ..lineTo(size.width * 0.73, size.height)
      ..quadraticBezierTo(
        size.width * 0.81,
        size.height * 0.48,
        size.width * 0.81,
        0,
      )
      ..close();

    canvas.drawPath(
      panelPath,
      panelPaint,
    );

    // Soft glossy highlight
    final highlightPaint = Paint()
      ..isAntiAlias = true
      ..color = Colors.white.withValues(
        alpha: 0.22,
      );

    final highlightPath = Path()
      ..moveTo(size.width * 0.87, 0)
      ..lineTo(size.width, 0)
      ..lineTo(size.width, size.height)
      ..lineTo(size.width * 0.80, size.height)
      ..quadraticBezierTo(
        size.width * 0.88,
        size.height * 0.48,
        size.width * 0.87,
        0,
      )
      ..close();

    canvas.drawPath(
      highlightPath,
      highlightPaint,
    );
  }

  @override
  bool shouldRepaint(
      covariant _DualTonePainter oldDelegate,
      ) {
    return false;
  }
}

// =====================================================
// PREMIUM WHITE CALENDAR ILLUSTRATION
// =====================================================

class _LiveCalendarPainter extends CustomPainter {
  const _LiveCalendarPainter();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();

    canvas.scale(
      size.width / 90,
      size.height / 90,
    );

    final paint = Paint()
      ..isAntiAlias = true;

    void roundedRect(
        double x,
        double y,
        double width,
        double height,
        double radius,
        Color color,
        ) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(
            x,
            y,
            width,
            height,
          ),
          Radius.circular(radius),
        ),
        paint..color = color,
      );
    }

    // Calendar outer white body
    roundedRect(
      10,
      19,
      70,
      65,
      12,
      Colors.white,
    );

    // Calendar header
    roundedRect(
      15,
      24,
      60,
      15,
      5,
      const Color(0xFFBFE2DD),
    );

    // Calendar inner surface
    roundedRect(
      15,
      42,
      60,
      37,
      6,
      const Color(0xFFE9F1F0),
    );

    // Calendar binding rings
    final ringPaint = Paint()
      ..color = Colors.white
      ..strokeWidth = 7
      ..strokeCap = StrokeCap.round;

    canvas.drawLine(
      const Offset(28, 11),
      const Offset(28, 26),
      ringPaint,
    );

    canvas.drawLine(
      const Offset(62, 11),
      const Offset(62, 26),
      ringPaint,
    );

    // Calendar date boxes
    for (final x in <double>[23, 40, 57]) {
      for (final y in <double>[46, 62]) {
        roundedRect(
          x,
          y,
          11,
          11,
          2.5,
          const Color(0xFF0B9586),
        );
      }
    }

    canvas.restore();
  }

  @override
  bool shouldRepaint(
      covariant _LiveCalendarPainter oldDelegate,
      ) {
    return false;
  }
}
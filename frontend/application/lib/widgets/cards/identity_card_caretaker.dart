import 'package:flutter/material.dart' hide Text;

import '../../l10n/tr_text.dart';
import '../../utils/app_colors.dart';

/// Header card with a wave, a round avatar and centred details.
class IdentityCard extends StatelessWidget {
  const IdentityCard({
    super.key,
    required this.avatar,
    required this.title,
    this.subtitle,
    this.badge,
    this.verified = false,
    this.subtitleIcon,
  });

  /// Content of the round avatar (initials, icon or photo).
  final Widget avatar;
  final String title;
  final String? subtitle;
  final Widget? badge;
  final bool verified;
  final IconData? subtitleIcon;

  @override
  Widget build(BuildContext context) {
    final line = subtitle;
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: AppColors.border),
        boxShadow: AppColors.cardShadow,
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(26),
        child: Stack(
          children: [
            const Positioned(
              left: 0,
              right: 0,
              top: 0,
              height: 150,
              child: CustomPaint(
                painter: _ProfileWavePainter(AppColors.headerGradient),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 72, 20, 22),
              child: SizedBox(
                width: double.infinity,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Stack(
                      clipBehavior: Clip.none,
                      children: [
                        Container(
                          width: 110,
                          height: 110,
                          alignment: Alignment.center,
                          clipBehavior: Clip.antiAlias,
                          decoration: const BoxDecoration(
                            color: AppColors.tonal,
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(
                                color: Color(0x1F2BAE9F),
                                blurRadius: 25,
                                offset: Offset(0, 5),
                              ),
                            ],
                          ),
                          foregroundDecoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white, width: 7),
                          ),
                          child: avatar,
                        ),
                        if (verified)
                          const Positioned(
                            right: 2,
                            bottom: 3,
                            child: CircleAvatar(
                              radius: 15,
                              backgroundColor: Colors.white,
                              child: CircleAvatar(
                                radius: 12,
                                backgroundColor: AppColors.primary,
                                child: Icon(Icons.check_rounded,
                                    size: 13, color: Colors.white),
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Text(title,
                        textAlign: TextAlign.center,
                        style: Theme.of(context)
                            .textTheme
                            .headlineSmall
                            ?.copyWith(fontWeight: FontWeight.w800)),
                    if (line != null) ...[
                      const SizedBox(height: 6),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          if (subtitleIcon != null) ...[
                            Icon(subtitleIcon,
                                size: 17, color: AppColors.primary),
                            const SizedBox(width: 5),
                          ],
                          Flexible(
                            child: Text(line,
                                textAlign: TextAlign.center,
                                style: Theme.of(context)
                                    .textTheme
                                    .titleMedium
                                    ?.copyWith(fontWeight: FontWeight.w500)),
                          ),
                        ],
                      ),
                    ],
                    if (badge != null) ...[
                      const SizedBox(height: 12),
                      badge!,
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProfileWavePainter extends CustomPainter {
  const _ProfileWavePainter(this.gradient);

  final Gradient gradient;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..shader = gradient.createShader(
        Rect.fromLTWH(0, 0, size.width, size.height),
      );

    final path = Path()
      ..moveTo(0, 0)
      ..lineTo(size.width, 0)
      ..lineTo(size.width, size.height * 0.72)
      ..cubicTo(
        size.width * 0.78,
        size.height * 1.05,
        size.width * 0.58,
        size.height * 0.70,
        size.width * 0.40,
        size.height * 0.88,
      )
      ..cubicTo(
        size.width * 0.22,
        size.height * 1.08,
        size.width * 0.12,
        size.height * 0.80,
        0,
        size.height * 0.88,
      )
      ..close();

    canvas.drawPath(path, paint);

    // Soft decorative wave
    final wavePaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.10)
      ..style = PaintingStyle.fill;

    final wavePath = Path()
      ..moveTo(0, size.height * 0.38)
      ..cubicTo(
        size.width * 0.25,
        size.height * 0.05,
        size.width * 0.48,
        size.height * 0.55,
        size.width,
        size.height * 0.20,
      )
      ..lineTo(size.width, size.height * 0.48)
      ..cubicTo(
        size.width * 0.65,
        size.height * 0.85,
        size.width * 0.30,
        size.height * 0.30,
        0,
        size.height * 0.72,
      )
      ..close();

    canvas.drawPath(wavePath, wavePaint);

    // Decorative dots
    final dotPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.55);

    canvas.drawCircle(
      Offset(size.width * 0.15, size.height * 0.38),
      3,
      dotPaint,
    );

    canvas.drawCircle(
      Offset(size.width * 0.90, size.height * 0.28),
      3,
      dotPaint,
    );

    canvas.drawCircle(
      Offset(size.width * 0.84, size.height * 0.48),
      2,
      dotPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _ProfileWavePainter oldDelegate) {
    return oldDelegate.gradient != gradient;
  }
}

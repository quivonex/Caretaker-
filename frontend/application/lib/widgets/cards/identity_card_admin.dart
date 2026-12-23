import 'package:flutter/material.dart' hide Text;

import '../../l10n/tr_text.dart';
import '../../utils/app_colors.dart';

/// Compact horizontal identity banner.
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

  final Widget avatar;
  final String title;
  final String? subtitle;
  final Widget? badge;
  final bool verified;
  final IconData? subtitleIcon;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: AppColors.headerGradient,
        boxShadow: AppColors.cardShadow,
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: Stack(
          children: [
            const Positioned.fill(
              child: CustomPaint(painter: _ProfileWavePainter()),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 22, 16, 30),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final avatarSize = constraints.maxWidth < 280 ? 64.0 : 84.0;
                  return Row(
                    children: [
                      Stack(
                        clipBehavior: Clip.none,
                        children: [
                          Container(
                            width: avatarSize,
                            height: avatarSize,
                            padding: const EdgeInsets.all(4),
                            decoration: const BoxDecoration(
                              color: Colors.white,
                              shape: BoxShape.circle,
                              boxShadow: [BoxShadow(color: Color(0x330A4F49), blurRadius: 12, offset: Offset(0, 4))],
                            ),
                            child: ClipOval(
                              child: ColoredBox(
                                color: AppColors.tonal,
                                child: Center(
                                  child: FittedBox(fit: BoxFit.scaleDown, child: avatar),
                                ),
                              ),
                            ),
                          ),
                          if (verified)
                            const Positioned(
                              right: 0,
                              bottom: 0,
                              child: CircleAvatar(
                                radius: 12,
                                backgroundColor: Colors.white,
                                child: CircleAvatar(
                                  radius: 9,
                                  backgroundColor: AppColors.primary,
                                  child: Icon(Icons.check_rounded, size: 13, color: Colors.white),
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(title, style: const TextStyle(color: Colors.white, fontSize: 21, fontWeight: FontWeight.w800)),
                            if (subtitle != null) ...[
                              const SizedBox(height: 7),
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  if (subtitleIcon != null) ...[
                                    Icon(subtitleIcon, size: 15, color: Colors.white),
                                    const SizedBox(width: 5),
                                  ],
                                  Expanded(child: Text(subtitle!, style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w500))),
                                ],
                              ),
                            ],
                            if (badge != null) ...[
                              const SizedBox(height: 10),
                              FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: badge!),
                            ],
                          ],
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProfileWavePainter extends CustomPainter {
  const _ProfileWavePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final wave = Path()
      ..moveTo(0, h * .90)
      ..cubicTo(w * .35, h * .68, w * .62, h * 1.06, w, h * .58)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(wave, Paint()..color = Colors.white.withValues(alpha: .13));
    final lowerWave = Path()
      ..moveTo(0, h * .97)
      ..cubicTo(w * .40, h * .80, w * .72, h * 1.02, w, h * .77)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(lowerWave, Paint()..color = Colors.white.withValues(alpha: .12));
    canvas.drawCircle(Offset(w * .96, h * .05), w * .23, Paint()..color = Colors.white.withValues(alpha: .06));
  }

  @override
  bool shouldRepaint(covariant _ProfileWavePainter oldDelegate) => false;
}

import 'package:flutter/material.dart' hide Text;

import '../../l10n/tr_text.dart';
import '../../utils/app_colors.dart';

class HeroCard extends StatelessWidget {
  const HeroCard({
    super.key,
    required this.chip,
    required this.title,
    required this.message,
    bool useMedicalIllustration = false,
  });

  final String chip;
  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (chip.trim().toLowerCase() == 'admin panel') {
          return _buildReferenceBanner(constraints.maxWidth);
        }
        return _buildBanner();
      },
    );
  }

  Widget _buildReferenceBanner(double width) {
    final unit = (width / 460).clamp(0.60, 1.45).toDouble();
    final corner = BorderRadius.circular(21 * unit);
    const cyan = Color(0xFF65BCB2);
    final titleStyle = TextStyle(
      fontSize: 28.5 * unit,
      color: Colors.white,
      fontWeight: FontWeight.w800,
      letterSpacing: -0.55 * unit,
      height: 1.06,
    );
    final highlightEase = title.trimRight().endsWith(' ease');
    final trimmedTitle = title.trimRight();
    final lead = highlightEase
        ? trimmedTitle.substring(0, trimmedTitle.length - ' ease'.length)
        : title;
    final splitAt = lead.lastIndexOf(' ');
    final separateLastWord = highlightEase && splitAt > 0;

    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: corner,
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFF193330),
            Color(0xFF265A54),
            Color(0xFF4C938A),
          ],
        ),
        border: Border.all(color: const Color(0xFFD0E9E6)),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF1A3532).withValues(alpha: 0.48),
            blurRadius: 10 * unit,
            offset: Offset(0, 7 * unit),
          ),
          BoxShadow(
            color: const Color(0xFF3E978D).withValues(alpha: 0.30),
            blurRadius: 22 * unit,
            spreadRadius: 1 * unit,
            offset: Offset(0, 4 * unit),
          ),
        ],
      ),
      child: Padding(
        padding: EdgeInsets.only(bottom: 5.5 * unit),
        child: ClipRRect(
          borderRadius: corner,
          child: Stack(
            children: [
              const Positioned.fill(
                child: CustomPaint(painter: _ReferenceBannerPainter()),
              ),
              Positioned.fill(
                child: Align(
                  alignment: Alignment.topRight,
                  child: FractionallySizedBox(
                    widthFactor: 0.56,
                    heightFactor: 1,
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        final artworkHeight = (width * 0.415)
                            .clamp(0.0, constraints.maxHeight)
                            .toDouble();
                        return Align(
                          alignment: const Alignment(1, -0.06),
                          child: SizedBox(
                            width: constraints.maxWidth,
                            height: artworkHeight,
                            child: Image.asset(
                              'assets/images/herocard.png',
                              fit: BoxFit.contain,
                              alignment: Alignment.centerRight,
                              excludeFromSemantics: true,
                              errorBuilder: (context, error, stackTrace) =>
                              const _HealthcareIllustration(),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),
              ),
              ConstrainedBox(
                constraints: BoxConstraints(minHeight: width * 0.414),
                child: Padding(
                  padding: EdgeInsets.fromLTRB(
                    width * 0.056,
                    23 * unit,
                    width * 0.49,
                    22 * unit,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      DecoratedBox(
                        decoration: BoxDecoration(
                          color: const Color(0x208EC8C0),
                          borderRadius: BorderRadius.circular(30),
                          border: Border.all(color: const Color(0x999BC3BE)),
                        ),
                        child: Padding(
                          padding: EdgeInsets.symmetric(
                            horizontal: 11 * unit,
                            vertical: 6 * unit,
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.favorite_rounded,
                                size: 16 * unit,
                                color: const Color(0xFFC57F82),
                                shadows: const [
                                  Shadow(
                                    blurRadius: 2,
                                    color: Color(0x99DAADAE),
                                    offset: Offset(0, -1),
                                  ),
                                ],
                              ),
                              SizedBox(width: 6 * unit),
                              Flexible(
                                child: Text(
                                  chip,
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 13.5 * unit,
                                    fontWeight: FontWeight.w600,
                                    height: 1.13,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      SizedBox(height: 11.5 * unit),
                      if (separateLastWord)
                        Text(lead.substring(0, splitAt), style: titleStyle),
                      Text.rich(
                        TextSpan(
                          text: separateLastWord
                              ? '${lead.substring(splitAt + 1)} '
                              : highlightEase
                              ? '$lead '
                              : title,
                          children: [
                            if (highlightEase)
                              WidgetSpan(
                                alignment: PlaceholderAlignment.baseline,
                                baseline: TextBaseline.alphabetic,
                                child: CustomPaint(
                                  foregroundPainter: const _EaseUnderlinePainter(),
                                  child: Padding(
                                    padding: EdgeInsets.only(bottom: 9 * unit),
                                    child: Text(
                                      'ease',
                                      style: titleStyle.copyWith(
                                        color: const Color(0xFFB6965C),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                        style: titleStyle,
                      ),
                      SizedBox(height: 8 * unit),
                      Row(
                        children: [
                          Icon(
                            Icons.person_rounded,
                            color: const Color(0xFFD7ECE9),
                            size: 17.5 * unit,
                          ),
                          SizedBox(width: 7 * unit),
                          Flexible(
                            child: Text(
                              message,
                              style: TextStyle(
                                color: const Color(0xFFF6FBFA),
                                fontWeight: FontWeight.w600,
                                fontSize: 12.8 * unit,
                                height: 1.24,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              Positioned.fill(
                child: IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: corner,
                      border: Border.all(color: cyan, width: 1.9 * unit),
                    ),
                    child: Padding(
                      padding: EdgeInsets.all(3 * unit),
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(18 * unit),
                          border: Border.all(color: const Color(0x7985C4BC)),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBanner() {
    return Container(
      width: double.infinity,
      constraints: const BoxConstraints(minHeight: 166),
      padding: const EdgeInsets.only(bottom: 6),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [
            Color(0xFF193431),
            Color(0xFF33776F),
          ],
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF1F4A45).withValues(alpha: 0.40),
            blurRadius: 22,
            spreadRadius: 1,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: Stack(
          children: [
            // Smooth gradient background
            const Positioned.fill(
              child: CustomPaint(
                painter: _SmoothBannerPainter(),
              ),
            ),

            // Banner content
            Padding(
              padding: const EdgeInsets.all(18),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(
                    flex: 5,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // Admin panel with red heart
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.16),
                            borderRadius: BorderRadius.circular(30),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.25),
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.favorite_rounded,
                                color: Color(0xFFC98888),
                                size: 13,
                              ),
                              const SizedBox(width: 6),
                              Flexible(
                                child: Text(
                                  chip,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(height: 12),

                        // Dynamic title
                        Text(
                          title,
                          style: const TextStyle(
                            fontSize: 25,
                            height: 1.15,
                            color: Colors.white,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.5,
                          ),
                        ),

                        const SizedBox(height: 9),

                        // Dynamic welcome message
                        Text(
                          message,
                          style: TextStyle(
                            fontSize: 12,
                            height: 1.4,
                            color: Colors.white.withValues(alpha: 0.90),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(width: 10),

                  // Healthcare illustration
                  Expanded(
                    flex: 4,
                    child: const _HealthcareIllustration(),
                  ),
                ],
              ),
            ),
            Positioned.fill(
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: const Color(0xFF9CBEB9),
                      width: 2,
                    ),
                  ),
                ),
              ),
            ),
            Positioned.fill(
              child: IgnorePointer(
                child: Padding(
                  padding: const EdgeInsets.all(4),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.20),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SmoothBannerPainter extends CustomPainter {
  const _SmoothBannerPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final background = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.centerLeft,
        end: Alignment.centerRight,
        colors: [
          Color(0xFF1E3B38),
          Color(0xFF255852),
          Color(0xFF30746C),
          Color(0xFF0B9586),
        ],
        stops: [0.0, 0.48, 0.76, 1.0],
      ).createShader(rect);
    canvas.drawRect(rect, background);

    final glow = Paint()
      ..shader = RadialGradient(
        colors: [Colors.white.withValues(alpha: 0.19), Colors.transparent],
      ).createShader(Rect.fromCircle(
        center: Offset(size.width * 0.83, size.height * 0.48),
        radius: size.height * 0.65,
      ));
    canvas.drawRect(rect, glow);
  }

  @override
  bool shouldRepaint(covariant _SmoothBannerPainter oldDelegate) => false;
}

class _HealthcareIllustration extends StatelessWidget {
  const _HealthcareIllustration();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 130,
      child: FittedBox(
        fit: BoxFit.contain,
        child: SizedBox(
          width: 120,
          height: 130,
          child: Stack(
            alignment: Alignment.center,
            children: [
              // Lavender background circle
              Container(
                width: 108,
                height: 108,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  color: Color(0xFF94B8B3),
                ),
              ),

              // Decorative plus icon
              const Positioned(
                top: 10,
                right: 4,
                child: Icon(
                  Icons.add_rounded,
                  color: Color(0xFF33776F),
                  size: 19,
                ),
              ),

              // Secondary clipboard layer
              Positioned(
                top: 19,
                left: 28,
                child: Transform.rotate(
                  angle: 0.16,
                  child: Container(
                    width: 76,
                    height: 100,
                    decoration: BoxDecoration(
                      color: const Color(0xFF468078),
                      borderRadius: BorderRadius.circular(13),
                    ),
                  ),
                ),
              ),

              // Main white clipboard
              Positioned(
                top: 15,
                left: 17,
                child: Container(
                  width: 78,
                  height: 104,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(13),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.primaryDark.withValues(
                          alpha: 0.15,
                        ),
                        blurRadius: 10,
                        offset: const Offset(2, 5),
                      ),
                    ],
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      // Medical plus icon
                      Container(
                        width: 34,
                        height: 34,
                        decoration: const BoxDecoration(
                          color: Color(0xFFCEDFDD),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.add_rounded,
                          color: AppColors.primary,
                          size: 29,
                        ),
                      ),

                      const SizedBox(height: 9),

                      // Checklist rows
                      for (int i = 0; i < 3; i++)
                        Padding(
                          padding: const EdgeInsets.only(
                            bottom: 4,
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.check_circle_rounded,
                                size: 9,
                                color: AppColors.primary,
                              ),
                              const SizedBox(width: 5),
                              Expanded(
                                child: Container(
                                  height: 4,
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFA0C0BC),
                                    borderRadius:
                                    BorderRadius.circular(5),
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

              // Clipboard top clip
              Positioned(
                top: 8,
                left: 38,
                child: Container(
                  width: 36,
                  height: 14,
                  decoration: BoxDecoration(
                    color: const Color(0xFF468078),
                    borderRadius: BorderRadius.circular(5),
                  ),
                ),
              ),

              // Verified check badge
              Positioned(
                right: 0,
                bottom: 3,
                child: Container(
                  width: 37,
                  height: 37,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        AppColors.primary,
                        AppColors.primaryDark,
                      ],
                    ),
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: Colors.white,
                      width: 3,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.primary.withValues(
                          alpha: 0.20,
                        ),
                        blurRadius: 8,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: const Icon(
                    Icons.check_rounded,
                    color: Colors.white,
                    size: 23,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EaseUnderlinePainter extends CustomPainter {
  const _EaseUnderlinePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final bottom = size.height;
    final path = Path()
      ..moveTo(0, bottom - 1)
      ..quadraticBezierTo(size.width * 0.54, bottom - 10, size.width, bottom - 3)
      ..quadraticBezierTo(size.width * 0.53, bottom - 5, 0, bottom - 1)
      ..close();
    canvas.drawPath(path, Paint()..color = const Color(0xFFB7965E));
  }

  @override
  bool shouldRepaint(covariant _EaseUnderlinePainter oldDelegate) => false;
}


class _ReferenceBannerPainter extends CustomPainter {
  const _ReferenceBannerPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final frame = Offset.zero & size;
    canvas.drawRect(
      frame,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.bottomRight,
          stops: [0, 0.56, 1],
          colors: [
            Color(0xFF1B3834),
            Color(0xFF2D5A54),
            Color(0xFF2C6B63),
          ],
        ).createShader(frame),
    );

    canvas.save();
    canvas.scale(size.width, size.height);

    const normalized = Rect.fromLTWH(0, 0, 1, 1);
    canvas.drawRect(
      normalized,
      Paint()
        ..shader = const RadialGradient(
          colors: [Color(0xA23F988E), Color(0x353E978D), Color(0x003E978D)],
          stops: [0, 0.52, 1],
        ).createShader(const Rect.fromLTWH(0.40, 0.29, 0.88, 1.05)),
    );

    // Soft glossy reflection, behind the artwork and text.
    canvas.drawRect(
      normalized,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0x30FFFFFF),
            Color(0x0CFFFFFF),
            Color(0x00FFFFFF),
          ],
          stops: [0, 0.25, 0.65],
        ).createShader(normalized),
    );

    final shine = Path()
      ..moveTo(0.08, 0)
      ..lineTo(0.32, 0)
      ..lineTo(0.66, 1)
      ..lineTo(0.49, 1)
      ..close();
    canvas.drawPath(
      shine,
      Paint()
        ..shader = const LinearGradient(
          colors: [Color(0x00FFFFFF), Color(0x13FFFFFF), Color(0x00FFFFFF)],
        ).createShader(normalized),
    );

    final topSweep = Path()
      ..moveTo(0.70, 0)
      ..lineTo(1, 0)
      ..lineTo(1, 0.10)
      ..cubicTo(0.975, 0.20, 0.926, 0.28, 0.865, 0.31)
      ..cubicTo(0.92, 0.18, 0.89, 0.09, 0.70, 0)
      ..close();
    canvas.drawPath(
      topSweep,
      Paint()
        ..shader = const LinearGradient(
          colors: [Color(0x003E968C), Color(0xFF39887F)],
        ).createShader(const Rect.fromLTRB(0.69, 0, 1, 0.34)),
    );

    final wave = Path()
      ..moveTo(0, 0.965)
      ..cubicTo(0.22, 1.045, 0.40, 0.82, 0.56, 0.84)
      ..cubicTo(0.61, 0.85, 0.64, 0.87, 0.67, 0.895)
      ..cubicTo(0.55, 0.82, 0.46, 0.935, 0.405, 1)
      ..lineTo(0, 1)
      ..close();
    canvas.drawPath(
      wave,
      Paint()
        ..shader = const LinearGradient(
          colors: [Color(0xFF5CA79D), Color(0xFF3D9187), Color(0x15368178)],
        ).createShader(const Rect.fromLTRB(0, 0.81, 0.70, 1)),
    );

    final corners = Path()
      ..moveTo(0, 0.82)
      ..cubicTo(0.045, 0.912, 0.12, 0.975, 0.24, 1)
      ..lineTo(0, 1)
      ..close()
      ..moveTo(1, 0.82)
      ..cubicTo(0.954, 0.914, 0.89, 0.978, 0.81, 1)
      ..lineTo(1, 1)
      ..close();
    canvas.drawPath(
      corners,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color(0xFFE0D6B9),
            Color(0xFFC6AF80),
            Color(0xFFA38650),
          ],
          stops: [0, 0.48, 1],
        ).createShader(const Rect.fromLTRB(0, 0.82, 1, 1)),
    );
    // Thin top-edge reflection for a polished glass finish.
    final edge = Path()
      ..moveTo(0.055, 0.018)
      ..quadraticBezierTo(0.48, 0.006, 0.94, 0.018);
    canvas.drawPath(
      edge,
      Paint()
        ..color = const Color(0xAFFFFFFF)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.004
        ..strokeCap = StrokeCap.round,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _ReferenceBannerPainter oldDelegate) => false;
}

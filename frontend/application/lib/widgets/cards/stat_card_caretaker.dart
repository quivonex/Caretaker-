import 'package:flutter/material.dart' hide Text;

import '../../l10n/tr_text.dart';
import '../../utils/app_colors.dart';
import '../../utils/helpers.dart';
import 'stat_card.dart' show Stat;

/// Premium elevated hexagon statistic card.
class StatCard extends StatefulWidget {
  const StatCard(
      this.stat, {
        super.key,
        required this.color,
        required this.background,
        this.gradientStart,
        this.tintValue = true,
        this.premium = false,
        this.onTap,
      });

  final Stat stat;
  final Color color;
  final Color background;
  final Color? gradientStart;
  final bool tintValue;
  final bool premium;
  final VoidCallback? onTap;

  @override
  State<StatCard> createState() => _StatCardState();
}

class _StatCardState extends State<StatCard> {
  bool _pressed = false;
  bool _hovered = false;
  Stat get stat => widget.stat;
  Color get color => widget.color;
  Color? get gradientStart => widget.gradientStart;
  VoidCallback? get onTap => widget.onTap;

  @override
  Widget build(BuildContext context) {
    final lightColor = gradientStart ?? Color.lerp(color, Colors.white, 0.45)!;

    return AnimatedScale(
      scale: widget.premium
          ? (_pressed ? 0.96 : (_hovered ? 1.035 : 1.0))
          : 1.0,
      duration: const Duration(milliseconds: 150),
      curve: Curves.easeOutCubic,
      child: MediaQuery.withClampedTextScaling(
        maxScaleFactor: 1.15,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final badgeSize = (constraints.maxWidth * 0.72)
                .clamp(37.0, 48.0)
                .toDouble();

            return SizedBox(
              height: widget.premium ? badgeSize + 96 : 119,
              child: Stack(
                alignment: Alignment.topCenter,
                clipBehavior: Clip.none,
                children: [
                  // Bottom colored accent and card shadow.
                  Positioned(
                    top: 25,
                    left: 0,
                    right: 0,
                    bottom: 0,
                    child: Container(
                      decoration: BoxDecoration(
                        color: color,
                        borderRadius: BorderRadius.circular(19),
                        boxShadow: [
                          BoxShadow(
                            color: (widget.premium ? color : AppColors.primary)
                                .withValues(
                                  alpha: widget.premium ? 0.20 : 0.12,
                                ),
                            blurRadius: 10,
                            spreadRadius: 0,
                            offset: const Offset(0, 5),
                          ),
                        ],
                      ),
                    ),
                  ),

                  // Main white-to-pastel gradient card.
                  Positioned(
                    top: 25,
                    left: 0,
                    right: 0,
                    bottom: 4,
                    child: Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Colors.white,
                            widget.premium
                                ? widget.background
                                : AppColors.tonal,
                          ],
                        ),
                        borderRadius: BorderRadius.circular(19),
                        border: Border.all(color: Colors.white, width: 1.8),
                      ),
                      child: Padding(
                        padding: EdgeInsets.fromLTRB(
                          3,
                          widget.premium ? badgeSize - 17 : badgeSize - 20,
                          3,
                          8,
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            // Statistic value.
                            SizedBox(
                              height: 28,
                              width: double.infinity,
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(
                                  stat.value,
                                  maxLines: 1,
                                  style: const TextStyle(
                                    fontSize: 25,
                                    height: 1.05,
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.text,
                                    letterSpacing: -0.6,
                                  ),
                                ),
                              ),
                            ),

                            const SizedBox(height: 5),

                            // Responsive statistic label.
                            Flexible(
                              child: Center(
                                child: widget.premium
                                    ? SizedBox(
                                        width: double.infinity,
                                        child: FittedBox(
                                          fit: BoxFit.scaleDown,
                                          child: Text(
                                            stat.label == 'Services in progress'
                                                ? 'Services in\nprogress'
                                                : stat.label.replaceFirst(
                                                    ' ',
                                                    '\n',
                                                  ),
                                            textAlign: TextAlign.center,
                                            style: const TextStyle(
                                              fontSize: 12,
                                              height: 1.2,
                                              fontWeight: FontWeight.w700,
                                              color: AppColors.text,
                                            ),
                                          ),
                                        ),
                                      )
                                    : Text(
                                        stat.label,
                                        maxLines: 3,
                                        textAlign: TextAlign.center,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontSize: 10.5,
                                          height: 1.2,
                                          fontWeight: FontWeight.w600,
                                          color: AppColors.text,
                                        ),
                                      ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),

                  // Elevated gradient hexagon badge.
                  Positioned(
                    top: 0,
                    child: SizedBox(
                      width: badgeSize,
                      height: badgeSize,
                      child: CustomPaint(
                        painter: _HexagonBadgePainter(
                          lightColor: lightColor,
                          darkColor: color,
                          premium: widget.premium,
                        ),
                        child: Center(
                          child: Icon(
                            stat.icon,
                            size: badgeSize * 0.43,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                  ),

                  // Preserve existing tap and navigation behavior.
                  Positioned.fill(
                    child: Material(
                      color: Colors.transparent,
                      borderRadius: BorderRadius.circular(19),
                      child: InkWell(
                        onTap: onTap,
                        onHover: widget.premium && onTap != null
                            ? (value) => setState(() => _hovered = value)
                            : null,
                        hoverColor: widget.premium ? Colors.transparent : null,
                        overlayColor: widget.premium
                            ? const WidgetStatePropertyAll<Color>(
                                Colors.transparent,
                              )
                            : null,
                        onHighlightChanged: widget.premium && onTap != null
                            ? (value) => setState(() => _pressed = value)
                            : null,
                        borderRadius: BorderRadius.circular(19),
                        splashColor: AppColors.primary.withValues(alpha: 0.08),
                        highlightColor: AppColors.primary.withValues(
                          alpha: 0.04,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

/// Draws a rounded hexagon with a gradient and white outline.
class _HexagonBadgePainter extends CustomPainter {
  const _HexagonBadgePainter({
    required this.lightColor,
    required this.darkColor,
    this.premium = false,
  });

  final Color lightColor;
  final Color darkColor;
  final bool premium;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // Rounded hexagon shape.
    final path = Path()
      ..moveTo(w * 0.44, h * 0.045)
      ..quadraticBezierTo(
        w * 0.50,
        h * 0.01,
        w * 0.56,
        h * 0.045,
      )
      ..lineTo(w * 0.88, h * 0.23)
      ..quadraticBezierTo(
        w * 0.95,
        h * 0.27,
        w * 0.95,
        h * 0.35,
      )
      ..lineTo(w * 0.95, h * 0.65)
      ..quadraticBezierTo(
        w * 0.95,
        h * 0.73,
        w * 0.88,
        h * 0.77,
      )
      ..lineTo(w * 0.56, h * 0.95)
      ..quadraticBezierTo(
        w * 0.50,
        h * 0.99,
        w * 0.44,
        h * 0.95,
      )
      ..lineTo(w * 0.12, h * 0.77)
      ..quadraticBezierTo(
        w * 0.05,
        h * 0.73,
        w * 0.05,
        h * 0.65,
      )
      ..lineTo(w * 0.05, h * 0.35)
      ..quadraticBezierTo(
        w * 0.05,
        h * 0.27,
        w * 0.12,
        h * 0.23,
      )
      ..close();

    // Soft colored shadow.
    if (premium) {
      canvas.drawPath(path.shift(const Offset(0, 3)), Paint()
        ..color = darkColor.withValues(alpha: 0.25)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4));
    } else canvas.drawShadow(
      path,
      AppColors.primaryDark.withValues(alpha: 0.22),
      5,
      true,
    );

    // Soft-to-dark gradient.
    final gradientPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          lightColor,
          darkColor,
        ],
      ).createShader(
        Rect.fromLTWH(0, 0, w, h),
      );

    canvas.drawPath(path, gradientPaint);

    // Subtle glass highlight.
    canvas.save();
    canvas.clipPath(path);

    final highlight = Path()
      ..moveTo(0, 0)
      ..lineTo(w, 0)
      ..quadraticBezierTo(
        w * 0.75,
        h * 0.45,
        0,
        h * 0.62,
      )
      ..close();

    canvas.drawPath(
      highlight,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.09),
    );

    canvas.restore();

    // Premium white outline.
    canvas.drawPath(
      path,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.8
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(
      covariant _HexagonBadgePainter oldDelegate,
      ) {
    return oldDelegate.lightColor != lightColor ||
        oldDelegate.darkColor != darkColor || oldDelegate.premium != premium;
  }
}

/// Horizontal bars for backend breakdown data.
class BreakdownCard extends StatelessWidget {
  const BreakdownCard({
    super.key,
    required this.title,
    required this.counts,
  });

  final String title;
  final Map<String, int> counts;

  @override
  Widget build(BuildContext context) {
    final total = counts.values.fold<int>(
      0,
          (a, b) => a + b,
    );

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              title,
              style: Theme.of(context).textTheme.titleMedium,
            ),

            const SizedBox(height: 12),

            if (counts.isEmpty)
              const Text(
                'No data yet',
                style: TextStyle(
                  color: AppColors.textMuted,
                ),
              ),

            for (final entry in counts.entries) ...[
              Row(
                children: [
                  Expanded(
                    child: Text(Fmt.label(entry.key)),
                  ),
                  Text(
                    '${entry.value}',
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 6),

              LinearProgressIndicator(
                value: total == 0
                    ? 0
                    : entry.value / total,
                color: AppColors.status(entry.key),
                backgroundColor: AppColors.tonal,
                minHeight: 7,
                borderRadius: BorderRadius.circular(8),
              ),

              const SizedBox(height: 12),
            ],
          ],
        ),
      ),
    );
  }
}

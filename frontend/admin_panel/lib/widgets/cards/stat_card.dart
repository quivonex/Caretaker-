import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../utils/app_colors.dart';
import '../../utils/helpers.dart';
import 'admin_card.dart';

class Stat {
  const Stat(this.label, this.value, this.icon,
      {this.color = AppColors.primary, this.path, this.caption});

  final String label;
  final String value;
  final IconData icon;
  final Color color;

  /// Route opened when the card is tapped.
  final String? path;

  /// Small explanation below the value.
  final String? caption;
}

/// Label, large value and a tinted icon.
class StatCard extends StatelessWidget {
  const StatCard(this.stat, {super.key, this.onTap});

  final Stat stat;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return AdminCard(
      onTap: onTap,
      padding: const EdgeInsets.all(18),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  stat.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                      color: AppColors.textMuted,
                      fontSize: 13,
                      fontWeight: FontWeight.w500),
                ),
                const SizedBox(height: 8),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    stat.value,
                    maxLines: 1,
                    style: const TextStyle(
                        color: AppColors.text,
                        fontSize: 26,
                        height: 1.2,
                        fontWeight: FontWeight.w700),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  stat.caption ??
                      (stat.path == null ? 'Live data' : 'View details'),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                      color: AppColors.textSubtle, fontSize: 12),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          AdminIconTile(stat.icon, size: 44, color: stat.color),
        ],
      ),
    );
  }
}

/// Donut chart with a legend for a "value -> count" map from the backend.
class BreakdownCard extends StatelessWidget {
  const BreakdownCard({super.key, required this.title, required this.counts});

  static const List<Color> _palette = [
    AppColors.primary,
    AppColors.info,
    AppColors.success,
    AppColors.warning,
    AppColors.danger,
    AppColors.primaryLight,
    AppColors.neutral,
  ];

  final String title;
  final Map<String, int> counts;

  @override
  Widget build(BuildContext context) {
    final total = counts.values.fold<int>(0, (a, b) => a + b);
    final entries = counts.entries.toList();
    final colors = [
      for (var i = 0; i < entries.length; i++) _palette[i % _palette.length],
    ];
    return Panel(
      title: title,
      child: total == 0
          ? const SizedBox(
              height: 132,
              child: Center(
                child: Text('No data yet',
                    style: TextStyle(color: AppColors.textMuted)),
              ),
            )
          : ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 132),
              child: Row(
                children: [
                  SizedBox(
                    width: 112,
                    height: 112,
                    child: CustomPaint(
                      painter: _DonutPainter(
                        [for (final e in entries) e.value],
                        colors,
                      ),
                      child: Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text('$total',
                                style: const TextStyle(
                                    fontSize: 20, fontWeight: FontWeight.w700)),
                            const Text('Total',
                                style: TextStyle(
                                    fontSize: 11, color: AppColors.textMuted)),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 20),
                  Expanded(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        for (var i = 0; i < entries.length; i++)
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 4),
                            child: Row(
                              children: [
                                Container(
                                  width: 9,
                                  height: 9,
                                  decoration: BoxDecoration(
                                      color: colors[i], shape: BoxShape.circle),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    Fmt.label(entries[i].key),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(fontSize: 12.5),
                                  ),
                                ),
                                Text('${entries[i].value}',
                                    style: const TextStyle(
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w700)),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}

class _DonutPainter extends CustomPainter {
  const _DonutPainter(this.values, this.colors);

  final List<int> values;
  final List<Color> colors;

  @override
  void paint(Canvas canvas, Size size) {
    final total = values.fold<int>(0, (a, b) => a + b);
    if (total == 0) return;
    const stroke = 16.0;
    final rect = (Offset.zero & size).deflate(stroke / 2);
    var start = -math.pi / 2;
    for (var i = 0; i < values.length; i++) {
      final sweep = values[i] / total * math.pi * 2;
      canvas.drawArc(
        rect,
        start,
        sweep,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = stroke
          ..color = colors[i],
      );
      start += sweep;
    }
  }

  @override
  bool shouldRepaint(covariant _DonutPainter oldDelegate) =>
      oldDelegate.values != values || oldDelegate.colors != colors;
}

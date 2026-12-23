import 'dart:math' as math;
import 'package:flutter/material.dart' hide Text;

import '../../l10n/tr_text.dart';
import '../../utils/app_colors.dart';
import '../../utils/helpers.dart';
import 'stat_card.dart' show Stat;
class StatCard extends StatelessWidget {
  const StatCard(
      this.stat,
      {
        super.key,
        required this.color,
        required this.background,
        this.tintValue = true,
        this.onTap,
      }
      );
  final Stat stat;
  final Color color;
  final Color background;
  final bool tintValue;
  final VoidCallback? onTap;
  @override Widget build(
      BuildContext context
      ) {
    final radius = BorderRadius.circular(
        16
    );
    final dark = switch (
    color.toARGB32(
    )
    ) {
      0xFF089A89 => const Color(0xFF0A4F49),
      0xFF40DFCD => const Color(0xFF48867E),
      0xFFF06A5F => const Color(0xFFA7716D),
      0xFF149687 => const Color(0xFF29534D),
      _ => Color.lerp(
          color,
          Colors.black,
          .20
      )!,
    };
    final edge = LinearGradient(
        colors: [
          color,
          dark
        ]
    );
    return Container(
      constraints: const BoxConstraints(
          minHeight: 106
      ),
      padding: const EdgeInsets.only(
          bottom: 3
      ),
      decoration: BoxDecoration(
        color: dark,
        borderRadius: radius,
        boxShadow: [
          BoxShadow(
              color: color.withValues(
                  alpha: .40
              ),
              blurRadius: 9,
              offset: const Offset(
                  0,
                  5
              )
          )
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: radius,
        clipBehavior: Clip.antiAlias,
        child: Ink(
          decoration: BoxDecoration(
            gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Colors.white,
                  background
                ]
            ),
            borderRadius: radius,
            border: Border.all(
                color: color,
                width: 1
            ),
          ),
          child: InkWell(
            onTap: onTap,
            borderRadius: radius,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                  12,
                  12,
                  12,
                  11
              ),
              child: Column(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                        children: [
                          Expanded(
                              child: Align(
                                  alignment: Alignment.centerLeft,
                                  child: FittedBox(
                                      fit: BoxFit.scaleDown,
                                      child: Text(
                                          stat.value,
                                          style: TextStyle(
                                              fontSize: 29,
                                              fontWeight: FontWeight.w800,
                                              height: 1.1,
                                              color: tintValue ? dark : AppColors.text
                                          )
                                      )
                                  )
                              )
                          ),
                          const SizedBox(
                              width: 6
                          ),
                          Container(
                              width: 38,
                              height: 38,
                              decoration: BoxDecoration(
                                  gradient: edge,
                                  borderRadius: BorderRadius.circular(
                                      11
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                        color: color.withValues(
                                            alpha: .28
                                        ),
                                        blurRadius: 9,
                                        offset: const Offset(
                                            0,
                                            3
                                        )
                                    )
                                  ]
                              ),
                              child: Icon(
                                  stat.icon,
                                  color: Colors.white,
                                  size: 23
                              )
                          ),
                        ]
                    ),
                    const SizedBox(
                        height: 9
                    ),
                    Row(
                        children: [
                          Expanded(
                              child: Text(
                                  stat.label,
                                  style: const TextStyle(
                                      fontSize: 12,
                                      height: 1.2,
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.textMuted
                                  )
                              )
                          ),
                          if (
                          onTap != null
                          ) Icon(
                              Icons.chevron_right_rounded,
                              size: 19,
                              color: color
                          ),
                        ]
                    ),
                    const SizedBox(
                        height: 9
                    ),
                    Container(
                        width: 34,
                        height: 3.5,
                        decoration: BoxDecoration(
                            gradient: edge,
                            borderRadius: BorderRadius.circular(
                                4
                            )
                        )
                    ),
                  ]
              ),
            ),
          ),
        ),
      ),
    );
  }
}
class BreakdownCard extends StatelessWidget {
  const BreakdownCard(
      {
        super.key,
        required this.title,
        required this.counts
      }
      );
  final String title;
  final Map<String,
      int> counts;
  int get _kind => switch (
  title.trim(
  ).toLowerCase(
  )
  ) {
    'assignments by status' => 1,
    'payments by status' => 2,
    'complaints by status' => 3,
    'performance' => 4,
    'notifications by type' => 5,
    _ => 0,
  };
  int get _total => counts.values.fold(
      0,
          (
          a,
          b
          ) => a + b
  );
  Color _color(
      String key
      ) {
    if (
    _kind != 5
    ) return AppColors.status(
        key
    );
    const palette = [
      AppColors.primary,
      Color(0xFF59C6B9),
      Color(0xFF0D726A),
      Color(0xFFB69E76),
      Color(0xFFC3908C)
    ];
    return palette[
    counts.keys.toList(
    ).indexOf(
        key
    ) % palette.length
    ];
  }
  @override
  Widget build(BuildContext context) {
    const icons = [
      Icons.donut_large_rounded,
      Icons.assignment_turned_in_outlined,
      Icons.payments_outlined,
      Icons.chat_bubble_outline_rounded,
      Icons.speed_rounded,
      Icons.notifications_none_rounded,
    ];

    const tones = [
      AppColors.primary,
      Color(0xFF59C6B9),
      Color(0xFF0D726A),
      Color(0xFFC3908C),
      Color(0xFF88704E),
      AppColors.primary,
    ];

    final tone = tones[_kind];
    final darkTone = Color.lerp(tone, Colors.black, 0.20)!;
    final lightTone = Color.lerp(Colors.white, tone, 0.13)!;
    final radius = BorderRadius.circular(18);

    return Container(
      padding: const EdgeInsets.only(
        bottom: 4,
      ),
      decoration: BoxDecoration(
        borderRadius: radius,
        gradient: LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: [
            darkTone,
            tone,
          ],
        ),
        boxShadow: [
          BoxShadow(
            color: tone.withValues(alpha: 0.28),
            blurRadius: 14,
            spreadRadius: 0.5,
            offset: const Offset(0, 6),
          ),
          BoxShadow(
            color: darkTone.withValues(alpha: 0.08),
            blurRadius: 5,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          borderRadius: radius,
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Colors.white,
              lightTone,
            ],
          ),
          border: Border.all(
            color: tone.withValues(alpha: 0.65),
            width: 1,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: tone.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    icons[_kind],
                    color: tone,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 11),
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: AppColors.text,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            const Divider(
              height: 1,
              color: AppColors.border,
            ),
            const SizedBox(height: 14),
            if (_total <= 0)
              _empty()
            else
              switch (_kind) {
                1 => _horizontal(),
                2 => _tiles(),
                3 => _vertical(),
                4 => _ring(true),
                5 => _segmented(),
                _ => _ring(false),
              },
          ],
        ),
      ),
    );
  }

  Widget _empty(
      ) => Row(
      children: [
        SizedBox(
            width: 84,
            height: 60,
            child: CustomPaint(
                painter: _EmptyAnalyticsPainter(
                    _kind
                ),
                child: (
                    _kind == 0 || _kind == 4
                ) ? Center(
                    child: Text(
                        _kind == 0 ? '0' : '—',
                        style: const TextStyle(
                            color: AppColors.primary,
                            fontSize: 20,
                            fontWeight: FontWeight.w800
                        )
                    )
                ) : null
            )
        ),
        const SizedBox(
            width: 14
        ),
        const Expanded(
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                      'No data yet',
                      style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: AppColors.text
                      )
                  ),
                  SizedBox(
                      height: 5
                  ),
                  Text(
                      'Analytics unavailable',
                      style: TextStyle(
                          fontSize: 11,
                          color: AppColors.textMuted
                      )
                  )
                ]
            )
        ),
      ]
  );
  Widget _legend(
      ) => Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (
        final e in counts.entries
        ) Padding(
            padding: const EdgeInsets.symmetric(
                vertical: 5
            ),
            child: Row(
                children: [
                  Container(
                      width: 9,
                      height: 9,
                      decoration: BoxDecoration(
                          color: _color(
                              e.key
                          ),
                          shape: BoxShape.circle
                      )
                  ),
                  const SizedBox(
                      width: 8
                  ),
                  Expanded(
                      child: Text(
                          Fmt.label(
                              e.key
                          ),
                          style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.textMuted
                          )
                      )
                  ),
                  const SizedBox(
                      width: 6
                  ),
                  Text(
                      '${e.value}',
                      style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: AppColors.text
                      )
                  )
                ]
            )
        )
      ]
  );
  Widget _ring(
      bool gauge
      ) {
    final excellent = counts.entries.where(
            (
            e
            ) => e.key.toUpperCase(
        ) == 'EXCELLENT'
    ).fold<int>(
        0,
            (
            a,
            e
            ) => a + e.value
    );
    final percent = (
        100 * excellent / _total
    ).round(
    );
    final chart = SizedBox(
        width: 110,
        height: gauge ? 84 : 110,
        child: CustomPaint(
          painter: _AnalyticsRingPainter(
              gauge ? [
                excellent,
                _total - excellent
              ] : counts.values.toList(
              ),
              gauge ? [
                AppColors.success,
                AppColors.tonal
              ] : counts.keys.map(
                  _color
              ).toList(
              ),
              gauge
          ),
          child: Align(
              alignment: gauge ? Alignment.bottomCenter : Alignment.center,
              child: Padding(
                  padding: const EdgeInsets.all(
                      16
                  ),
                  child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                                gauge ? '$percent%' : '$_total',
                                style: const TextStyle(
                                    fontSize: 24,
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.text
                                )
                            ),
                            Text(
                                gauge ? 'Excellent' : 'Total',
                                style: const TextStyle(
                                    fontSize: 10,
                                    color: AppColors.textMuted
                                )
                            )
                          ]
                      )
                  )
              )
          ),
        )
    );
    return LayoutBuilder(
        builder: (
            context,
            c
            ) => c.maxWidth < 240 ? Column(
            children: [
              chart,
              _legend(
              )
            ]
        ) : Row(
            children: [
              chart,
              const SizedBox(
                  width: 16
              ),
              Expanded(
                  child: _legend(
                  )
              )
            ]
        )
    );
  }
  Widget _horizontal(
      ) {
    final max = counts.values.fold<int>(
        0,
            (
            a,
            b
            ) => math.max(
            a,
            b
        )
    );
    return Column(
        children: [
          for (
          final e in counts.entries
          ) Padding(
              padding: const EdgeInsets.only(
                  bottom: 12
              ),
              child: Column(
                  children: [
                    Row(
                        children: [
                          Expanded(
                              child: Text(
                                  Fmt.label(
                                      e.key
                                  ),
                                  style: const TextStyle(
                                      fontSize: 12,
                                      color: AppColors.textMuted
                                  )
                              )
                          ),
                          Text(
                              '${e.value}',
                              style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.text
                              )
                          )
                        ]
                    ),
                    const SizedBox(
                        height: 6
                    ),
                    LinearProgressIndicator(
                        value: max == 0 ? 0.0 : (
                            e.value / max
                        ).clamp(
                            0.0,
                            1.0
                        ).toDouble(
                        ),
                        color: _color(
                            e.key
                        ),
                        backgroundColor: AppColors.tonal,
                        minHeight: 8,
                        borderRadius: BorderRadius.circular(
                            8
                        )
                    )
                  ]
              )
          )
        ]
    );
  }
  Widget _tiles(
      ) => LayoutBuilder(
      builder: (
          context,
          c
          ) {
        final columns = c.maxWidth >= 270 ? 3 : 2;
        final width = (
            c.maxWidth - (
                columns - 1
            ) * 8
        ) / columns;
        return Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (
              final e in counts.entries
              ) Container(
                  width: width,
                  padding: const EdgeInsets.all(
                      10
                  ),
                  decoration: BoxDecoration(
                      color: _color(
                          e.key
                      ).withValues(
                          alpha: .10
                      ),
                      borderRadius: BorderRadius.circular(
                          11
                      )
                  ),
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                                '${e.value}',
                                style: TextStyle(
                                    fontSize: 23,
                                    fontWeight: FontWeight.w800,
                                    color: _color(
                                        e.key
                                    )
                                )
                            )
                        ),
                        const SizedBox(
                            height: 5
                        ),
                        Text(
                            Fmt.label(
                                e.key
                            ),
                            style: const TextStyle(
                                fontSize: 11,
                                color: AppColors.textMuted
                            )
                        )
                      ]
                  )
              )
            ]
        );
      }
  );
  Widget _vertical(
      ) {
    final max = counts.values.fold<int>(
        0,
            (
            a,
            b
            ) => math.max(
            a,
            b
        )
    );
    return LayoutBuilder(
        builder: (
            context,
            c
            ) {
          final width = math.max(
              60.0,
              c.maxWidth / counts.length
          );
          return SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (
                    final e in counts.entries
                    ) SizedBox(
                        width: width,
                        child: Column(
                            children: [
                              SizedBox(
                                  height: 110,
                                  child: Column(
                                      mainAxisAlignment: MainAxisAlignment.end,
                                      children: [
                                        Text(
                                            '${e.value}',
                                            style: const TextStyle(
                                                fontSize: 12,
                                                fontWeight: FontWeight.w700,
                                                color: AppColors.text
                                            )
                                        ),
                                        const SizedBox(
                                            height: 5
                                        ),
                                        Container(
                                            width: 30,
                                            height: max == 0 ? 0.0 : 80 * (
                                                e.value / max
                                            ).clamp(
                                                0.0,
                                                1.0
                                            ).toDouble(
                                            ),
                                            decoration: BoxDecoration(
                                                color: _color(
                                                    e.key
                                                ),
                                                borderRadius: BorderRadius.circular(
                                                    5
                                                )
                                            )
                                        )
                                      ]
                                  )
                              ),
                              const SizedBox(
                                  height: 7
                              ),
                              Padding(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 3
                                  ),
                                  child: Text(
                                      Fmt.label(
                                          e.key
                                      ),
                                      textAlign: TextAlign.center,
                                      style: const TextStyle(
                                          fontSize: 11,
                                          color: AppColors.textMuted
                                      )
                                  )
                              )
                            ]
                        )
                    )
                  ]
              )
          );
        }
    );
  }
  Widget _segmented(
      ) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
            '$_total',
            style: const TextStyle(
                fontSize: 26,
                fontWeight: FontWeight.w800,
                color: AppColors.text
            )
        ),
        const Text(
            'Total notifications',
            style: TextStyle(
                fontSize: 11,
                color: AppColors.textMuted
            )
        ),
        const SizedBox(
            height: 12
        ),
        ClipRRect(
            borderRadius: BorderRadius.circular(
                7
            ),
            child: SizedBox(
                height: 14,
                child: Row(
                    children: [
                      for (
                      final e in counts.entries.where(
                              (
                              e
                              ) => e.value > 0
                      )
                      ) Expanded(
                          flex: e.value,
                          child: ColoredBox(
                              color: _color(
                                  e.key
                              )
                          )
                      )
                    ]
                )
            )
        ),
        const SizedBox(
            height: 10
        ),
        _legend(
        )
      ]
  );
}
class _AnalyticsRingPainter extends CustomPainter {
  _AnalyticsRingPainter(
      this.values,
      this.colors,
      this.gauge
      );
  final List<int> values;
  final List<Color> colors;
  final bool gauge;
  @override void paint(
      Canvas canvas,
      Size size
      ) {
    final radius = math.min(
        size.width / 2 - 7,
        gauge ? size.height - 14 : size.height / 2 - 7
    );
    if (
    radius <= 0
    ) return;
    final center = Offset(
        size.width / 2,
        gauge ? size.height - 7 : size.height / 2
    );
    final rect = Rect.fromCircle(
        center: center,
        radius: radius
    );
    final span = gauge ? math.pi : 2 * math.pi;
    double start = gauge ? math.pi : -math.pi / 2;
    final paint = Paint(
    )..style = PaintingStyle.stroke..strokeWidth = 11..color = AppColors.tonal;
    canvas.drawArc(
        rect,
        start,
        span,
        false,
        paint
    );
    final total = values.fold<int>(
        0,
            (
            a,
            b
            ) => a+b
    );
    if (
    total <= 0
    ) return;
    for (
    var i=0;
    i<values.length;
    i++
    ) {
      if (
      values[
      i
      ] <= 0
      ) continue;
      final sweep = span * values[
      i
      ] / total;
      final gap = gauge ? 0.0 : math.min(
          .045,
          sweep * .1
      );
      paint.color = colors[
      i
      ];
      canvas.drawArc(
          rect,
          start + gap / 2,
          sweep - gap,
          false,
          paint
      );
      start += sweep;
    }
  }
  @override bool shouldRepaint(
      covariant _AnalyticsRingPainter oldDelegate
      ) => true;
}
class _EmptyAnalyticsPainter extends CustomPainter {
  const _EmptyAnalyticsPainter(
      this.kind
      );
  final int kind;
  @override void paint(
      Canvas canvas,
      Size size
      ) {
    canvas.save(
    );
    canvas.scale(
        size.width / 84,
        size.height / 60
    );
    final p = Paint(
    )..color = const Color(0xFFCEDFDD);
    void tile(
        double x,
        double y,
        double w,
        double h
        ) => canvas.drawRRect(
        RRect.fromRectAndRadius(
            Rect.fromLTWH(
                x,
                y,
                w,
                h
            ),
            const Radius.circular(
                4
            )
        ),
        p
    );
    switch (
    kind
    ) {
      case 0: canvas.drawCircle(
          const Offset(
              42,
              30
          ),
          25,
          p..style=PaintingStyle.stroke..strokeWidth=7
      );
      break;
      case 1: for(
      var i=0;
      i<3;
      i++
      ) {
        tile(
            5,
            10.0+i*15,
            74.0-i*10,
            7
        );
      } break;
      case 2: for(
      var i=0;
      i<3;
      i++
      ) {
        tile(
            2.0+i*28,
            13,
            24,
            34
        );
      } break;
      case 3: for(
      var i=0;
      i<3;
      i++
      ) {
        final h=[
          19.0,
          34.0,
          26.0
        ][
        i
        ];
        tile(
            12.0+i*23,
            49-h,
            15,
            h
        );
      } break;
      case 4: canvas.drawArc(
          const Rect.fromLTWH(
              10,
              10,
              64,
              64
          ),
          math.pi,
          math.pi,
          false,
          p..style=PaintingStyle.stroke..strokeWidth=8..strokeCap=StrokeCap.round
      );
      break;
      case 5: tile(
          3,
          24,
          35,
          12
      );
      tile(
          41,
          24,
          23,
          12
      );
      tile(
          67,
          24,
          14,
          12
      );
      break;
    }
    canvas.restore(
    );
  }
  @override bool shouldRepaint(
      covariant _EmptyAnalyticsPainter oldDelegate
      ) => oldDelegate.kind != kind;
}

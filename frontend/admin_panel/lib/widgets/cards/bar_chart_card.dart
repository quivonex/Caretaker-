import 'package:flutter/material.dart';

import '../../utils/app_colors.dart';
import 'admin_card.dart';

/// One bar of a [BarChartCard].
class BarValue {
  const BarValue(this.label, this.value, this.display);

  final String label;
  final double value;

  /// Text shown above the bar.
  final String display;
}

/// Vertical bars inside a panel.
class BarChartCard extends StatelessWidget {
  const BarChartCard({
    super.key,
    required this.title,
    required this.bars,
    this.trailing,
  });

  final String title;
  final List<BarValue> bars;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    var highest = 0.0;
    for (final bar in bars) {
      if (bar.value > highest) highest = bar.value;
    }
    return Panel(
      title: title,
      trailing: trailing,
      child: SizedBox(
        height: 240,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final bar in bars)
              Expanded(
                child: Column(
                  children: [
                    Expanded(
                      child: LayoutBuilder(
                        builder: (context, box) {
                          // Room for the value above the tallest bar.
                          final space = box.maxHeight - 22;
                          final height = highest == 0
                              ? 2.0
                              : 2 + (space - 2) * bar.value / highest;
                          return Column(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              SizedBox(
                                height: 18,
                                child: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Text(bar.display,
                                      style: const TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w600)),
                                ),
                              ),
                              const SizedBox(height: 4),
                              Tooltip(
                                message: '${bar.label}: ${bar.display}',
                                child: Container(
                                  width: 34,
                                  height: height,
                                  decoration: const BoxDecoration(
                                    color: AppColors.primary,
                                    borderRadius: BorderRadius.vertical(
                                        top: Radius.circular(6)),
                                  ),
                                ),
                              ),
                            ],
                          );
                        },
                      ),
                    ),
                    const Divider(height: 1),
                    const SizedBox(height: 8),
                    Text(bar.label,
                        style: const TextStyle(
                            fontSize: 12, color: AppColors.textMuted)),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

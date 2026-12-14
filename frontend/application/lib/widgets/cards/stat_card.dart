import 'package:flutter/material.dart';

import '../common/design_variant.dart';
import 'stat_card_admin.dart' as admin;
import 'stat_card_caretaker.dart' as caretaker;
import '../simple/simple_design.dart' as simple;

/// One dashboard number. Shared by both designs.
class Stat {
  const Stat(
    this.label,
    this.value,
    this.icon, {
    this.path,
  });

  final String label;
  final String value;
  final IconData icon;
  final String? path;
}

/// Statistic card; see [useCaretakerDesign] for which design is shown.
class StatCard extends StatelessWidget {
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

  /// Caretaker design only.
  final Color? gradientStart;
  final bool tintValue;

  /// Caretaker design only.
  final bool premium;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => useSimpleDesign
      ? simple.StatCard(stat, onTap: onTap)
      : useCaretakerDesign(context)
      ? caretaker.StatCard(
          stat,
          color: color,
          background: background,
          gradientStart: gradientStart,
          tintValue: tintValue,
          premium: premium,
          onTap: onTap,
        )
      : admin.StatCard(
          stat,
          color: color,
          background: background,
          tintValue: tintValue,
          onTap: onTap,
        );
}

/// Breakdown chart card; see [useCaretakerDesign] for which design is shown.
class BreakdownCard extends StatelessWidget {
  const BreakdownCard({
    super.key,
    required this.title,
    required this.counts,
  });

  final String title;
  final Map<String, int> counts;

  @override
  Widget build(BuildContext context) => useSimpleDesign
      ? simple.BreakdownCard(title: title, counts: counts)
      : useCaretakerDesign(context)
      ? caretaker.BreakdownCard(title: title, counts: counts)
      : admin.BreakdownCard(title: title, counts: counts);
}

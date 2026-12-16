import 'package:flutter/material.dart';

import '../common/design_variant.dart';
import 'dashboard_view_admin.dart' as admin;
import 'dashboard_view_caretaker.dart' as caretaker;
import 'stat_card.dart';
import '../simple/simple_design.dart' as simple;

/// Content of a dashboard. Shared by both designs.
class DashboardData {
  const DashboardData({
    required this.stats,
    this.highlight,
    this.breakdowns = const <BreakdownCard>[],
    this.extra = const <Widget>[],
    this.top = const <Widget>[],
    this.layout,
  });

  final List<Stat> stats;
  final Stat? highlight;
  final List<BreakdownCard> breakdowns;
  final List<Widget> extra;

  /// Shown right after the greeting (simple design only), e.g. quick actions.
  final List<Widget> top;

  /// The role's own home layout, shown under the greeting instead of the
  /// default banner, actions and overview (simple design only).
  final List<Widget>? layout;
}

/// Dashboard page; see [useCaretakerDesign] for which design is shown.
class DashboardView extends StatelessWidget {
  const DashboardView({
    super.key,
    required this.load,
    required this.chip,
    required this.title,
    this.banner,
    this.bannerAction,
    this.onBannerAction,
  });

  final Future<DashboardData> Function() load;
  final String chip;
  final String title;

  /// Text of the teal home banner (simple design only).
  final String? banner;

  /// White button on the home banner (simple design only).
  final String? bannerAction;
  final void Function(BuildContext context)? onBannerAction;

  @override
  Widget build(BuildContext context) => useSimpleDesign
      ? simple.DashboardView(
          load: load,
          chip: chip,
          title: title,
          banner: banner ?? 'Compassionate\nCare Always',
          bannerAction: bannerAction,
          onBannerAction: onBannerAction,
        )
      : useCaretakerDesign(context)
      ? caretaker.DashboardView(load: load, chip: chip, title: title)
      : admin.DashboardView(load: load, chip: chip, title: title);
}

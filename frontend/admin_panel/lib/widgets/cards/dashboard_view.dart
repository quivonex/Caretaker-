import 'package:flutter/material.dart';

import '../app_bars/page_header.dart';
import '../common/async_view.dart';
import '../navigation/nav_item.dart';
import 'admin_card.dart';
import 'stat_card.dart';

class DashboardData {
  const DashboardData({
    required this.stats,
    this.breakdowns = const <BreakdownCard>[],
  });

  final List<Stat> stats;
  final List<BreakdownCard> breakdowns;
}

/// Responsive grid of statistics computed from backend data.
class DashboardView extends StatelessWidget {
  const DashboardView({super.key, required this.load});

  final Future<DashboardData> Function() load;

  @override
  Widget build(BuildContext context) {
    return AsyncView<DashboardData>(
      load: load,
      builder: (context, data, reload) => RefreshIndicator(
        onRefresh: reload,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: pagePadding(context),
          children: [
            SectionPageHeader(actions: [
              OutlinedButton.icon(
                icon: const Icon(Icons.refresh_rounded, size: 18),
                label: const Text('Refresh'),
                onPressed: () => reload(),
              ),
            ]),
            ResponsiveGrid(
              minWidth: 220,
              children: [
                for (final stat in data.stats)
                  StatCard(
                    stat,
                    onTap: stat.path == null
                        ? null
                        : () => goTo(context, stat.path!),
                  ),
              ],
            ),
            if (data.breakdowns.isNotEmpty) ...[
              const SizedBox(height: 16),
              ResponsiveGrid(
                minWidth: 320,
                maxColumns: 3,
                children: data.breakdowns,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

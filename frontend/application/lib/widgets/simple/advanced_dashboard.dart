import 'package:flutter/material.dart' hide Text;

import '../../l10n/tr_text.dart';
import '../../utils/app_colors.dart';
import '../../utils/helpers.dart';
import '../common/app_scope.dart';
import '../navigation/nav_item.dart';
import 'simple_design.dart' show SimpleCard;

/// Building blocks of the role dashboards: a teal header with key numbers,
/// a KPI grid, bar charts, money split bars, ranked lists and shortcuts.

void dashGo(BuildContext context, String? path) {
  if (path == null) return;
  const tabs = {'/', '/care-requests', '/caretakers', '/payments', '/profile',
      '/assignments', '/attendance', '/payouts', '/subscriptions'};
  if (tabs.contains(path)) {
    switchTab(context, path);
  } else {
    goTo(context, path);
  }
}

String greeting() {
  final h = DateTime.now().hour;
  if (h < 12) return 'Good morning';
  if (h < 17) return 'Good afternoon';
  return 'Good evening';
}

String todayLabel() {
  const days = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday',
      'Saturday', 'Sunday'];
  final now = DateTime.now();
  return '${days[now.weekday - 1]}, ${Fmt.date(Fmt.apiDate(now))}';
}

class HeaderKpi {
  const HeaderKpi(this.label, this.value, this.icon);
  final String label;
  final String value;
  final IconData icon;
}

/// Teal header: greeting, name, a line of context and up to 3 numbers.
class DashHeader extends StatelessWidget {
  const DashHeader({
    super.key,
    required this.subtitle,
    this.kpis = const [],
    this.action,
    this.onAction,
  });

  final String subtitle;
  final List<HeaderKpi> kpis;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final user = AppScope.of(context).session.user;
    final name = (user?.firstName ?? '').isNotEmpty
        ? user!.firstName
        : (user?.displayName ?? '');
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        gradient: const LinearGradient(
          colors: [AppColors.primaryDeep, AppColors.primary],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(todayLabel(),
              style: t.bodySmall?.copyWith(color: Colors.white70)),
          const SizedBox(height: 4),
          Text('${greeting()}${name.isEmpty ? '' : ', $name'}',
              style: t.titleLarge?.copyWith(
                  color: Colors.white, fontWeight: FontWeight.w700)),
          const SizedBox(height: 2),
          Text(subtitle,
              style: t.bodyMedium?.copyWith(color: const Color(0xFFDCEFEC))),
          if (kpis.isNotEmpty) ...[
            const SizedBox(height: 16),
            Row(
              children: [
                for (var i = 0; i < kpis.length; i++) ...[
                  if (i > 0) const SizedBox(width: 8),
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 10),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: .13),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(kpis[i].icon, color: Colors.white, size: 18),
                          const SizedBox(height: 6),
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: Text(kpis[i].value,
                                style: t.titleLarge?.copyWith(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w800)),
                          ),
                          Text(kpis[i].label,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: t.labelSmall
                                  ?.copyWith(color: Colors.white70)),
                        ],
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ],
          if (action != null) ...[
            const SizedBox(height: 14),
            FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: Colors.white,
                foregroundColor: AppColors.primaryDeep,
              ),
              onPressed: onAction,
              icon: const Icon(Icons.add_rounded),
              label: Text(action!),
            ),
          ],
        ],
      ),
    );
  }
}

/// Section heading with an optional link.
class DashTitle extends StatelessWidget {
  const DashTitle(this.text, {super.key, this.link, this.path});
  final String text;
  final String? link;
  final String? path;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(2, 22, 2, 10),
      child: Row(
        children: [
          Expanded(
            child: Text(text,
                style: t.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
          ),
          if (link != null)
            InkWell(
              onTap: () => dashGo(context, path),
              child: Text(link!,
                  style: t.bodySmall?.copyWith(
                      color: AppColors.primary, fontWeight: FontWeight.w600)),
            ),
        ],
      ),
    );
  }
}

class KpiItem {
  const KpiItem(this.icon, this.label, this.value,
      {this.color = AppColors.primary, this.caption, this.path});
  final IconData icon;
  final String label;
  final String value;
  final Color color;
  final String? caption;
  final String? path;
}

/// Two column grid of tappable numbers.
class KpiGrid extends StatelessWidget {
  const KpiGrid(this.items, {super.key});
  final List<KpiItem> items;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final rows = <Widget>[];
    for (var i = 0; i < items.length; i += 2) {
      rows.add(Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var j = i; j < i + 2; j++) ...[
                if (j > i) const SizedBox(width: 10),
                Expanded(
                  child: j >= items.length
                      ? const SizedBox()
                      : SimpleCard(
                          onTap: () => dashGo(context, items[j].path),
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Container(
                                    width: 34,
                                    height: 34,
                                    decoration: BoxDecoration(
                                      color: items[j]
                                          .color
                                          .withValues(alpha: .12),
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: Icon(items[j].icon,
                                        size: 19, color: items[j].color),
                                  ),
                                  const Spacer(),
                                  const Icon(Icons.chevron_right_rounded,
                                      size: 18, color: AppColors.textSubtle),
                                ],
                              ),
                              const SizedBox(height: 10),
                              FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: Alignment.centerLeft,
                                child: Text(items[j].value,
                                    style: t.headlineSmall?.copyWith(
                                        fontWeight: FontWeight.w800,
                                        color: AppColors.text)),
                              ),
                              Text(items[j].label,
                                  style: t.bodySmall?.copyWith(
                                      color: AppColors.text,
                                      fontWeight: FontWeight.w600)),
                              if (items[j].caption != null)
                                Text(items[j].caption!,
                                    maxLines: 2,
                                    style: t.labelSmall?.copyWith(
                                        color: AppColors.textSubtle)),
                            ],
                          ),
                        ),
                ),
              ],
            ],
          ),
        ),
      ));
    }
    return Column(children: rows);
  }
}

/// Horizontal bar chart of counts (e.g. requests by stage).
class BarChartCard extends StatelessWidget {
  const BarChartCard({super.key, required this.data, this.path, this.colors});
  final Map<String, int> data;
  final String? path;
  final List<Color>? colors;

  static const _palette = [
    Color(0xFF7ED5CB),
    Color(0xFF2BAE9F),
    AppColors.primary,
    AppColors.primaryDark,
    AppColors.primaryDeep,
  ];

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final max = data.values.fold<int>(0, (a, b) => b > a ? b : a);
    final entries = data.entries.toList();
    final palette = colors ?? _palette;
    return SimpleCard(
      onTap: path == null ? null : () => dashGo(context, path),
      child: Column(
        children: [
          for (var i = 0; i < entries.length; i++)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 5),
              child: Row(
                children: [
                  SizedBox(
                      width: 78,
                      child: Text(entries[i].key,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: t.bodySmall)),
                  Expanded(
                    child: LayoutBuilder(
                      builder: (context, c) {
                        final w = max == 0
                            ? 0.0
                            : c.maxWidth * entries[i].value / max;
                        return Stack(
                          children: [
                            Container(
                              height: 14,
                              decoration: BoxDecoration(
                                color: AppColors.fieldFill,
                                borderRadius: BorderRadius.circular(7),
                              ),
                            ),
                            AnimatedContainer(
                              duration: const Duration(milliseconds: 400),
                              height: 14,
                              width: w < 6 && entries[i].value > 0 ? 6 : w,
                              decoration: BoxDecoration(
                                color: palette[i % palette.length],
                                borderRadius: BorderRadius.circular(7),
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                  ),
                  SizedBox(
                    width: 34,
                    child: Text('${entries[i].value}',
                        textAlign: TextAlign.right,
                        style: t.bodyMedium
                            ?.copyWith(fontWeight: FontWeight.w700)),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class Segment {
  const Segment(this.label, this.amount, this.color);
  final String label;
  final double amount;
  final Color color;
}

/// Money split: one stacked bar with a legend of amounts.
class SplitBarCard extends StatelessWidget {
  const SplitBarCard({
    super.key,
    required this.title,
    required this.segments,
    this.path,
    this.action,
  });

  final String title;
  final List<Segment> segments;
  final String? path;
  final String? action;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final total = segments.fold<double>(0, (s, x) => s + x.amount);
    return SimpleCard(
      onTap: path == null ? null : () => dashGo(context, path),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                  child: Text(title,
                      style: t.titleSmall
                          ?.copyWith(fontWeight: FontWeight.w600))),
              Text(Fmt.money(total.toStringAsFixed(0)) ?? '',
                  style: t.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: SizedBox(
              height: 12,
              child: total == 0
                  ? const ColoredBox(color: AppColors.fieldFill)
                  : Row(
                      children: [
                        for (final s in segments)
                          if (s.amount > 0)
                            Expanded(
                              flex: (s.amount / total * 1000).round().clamp(1, 1000),
                              child: ColoredBox(color: s.color),
                            ),
                      ],
                    ),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              for (final s in segments)
                Expanded(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 8,
                        height: 8,
                        margin: const EdgeInsets.only(top: 5, right: 6),
                        decoration: BoxDecoration(
                            color: s.color, shape: BoxShape.circle),
                      ),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(s.label, style: t.labelSmall),
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerLeft,
                              child: Text(
                                  Fmt.money(s.amount.toStringAsFixed(0)) ?? '',
                                  style: t.bodyMedium?.copyWith(
                                      fontWeight: FontWeight.w700)),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
          if (action != null) ...[
            const SizedBox(height: 10),
            Align(
              alignment: Alignment.centerRight,
              child: Text('$action  ›',
                  style: t.bodySmall?.copyWith(
                      color: AppColors.primary, fontWeight: FontWeight.w700)),
            ),
          ],
        ],
      ),
    );
  }
}

class RankRow {
  const RankRow(this.name, this.subtitle, this.value, {this.badge});
  final String name;
  final String subtitle;
  final String value;
  final String? badge;
}

/// Numbered list (top caretakers, recent jobs ...).
class RankList extends StatelessWidget {
  const RankList(this.rows, {super.key, this.path, this.numbered = true});
  final List<RankRow> rows;
  final String? path;
  final bool numbered;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return SimpleCard(
      padding: const EdgeInsets.symmetric(vertical: 4),
      onTap: path == null ? null : () => dashGo(context, path),
      child: Column(
        children: [
          for (var i = 0; i < rows.length; i++) ...[
            if (i > 0) const Divider(height: 1, indent: 60),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 17,
                    backgroundColor: i == 0 && numbered
                        ? AppColors.orangeAccent.withValues(alpha: .2)
                        : AppColors.tonal,
                    foregroundColor: i == 0 && numbered
                        ? const Color(0xFFB4570F)
                        : AppColors.primaryDark,
                    child: Text(
                        numbered
                            ? '${i + 1}'
                            : (rows[i].name.isEmpty
                                ? '?'
                                : rows[i].name[0].toUpperCase()),
                        style: const TextStyle(fontWeight: FontWeight.w700)),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(rows[i].name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: t.bodyMedium
                                ?.copyWith(fontWeight: FontWeight.w600)),
                        Text(rows[i].subtitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: t.bodySmall),
                      ],
                    ),
                  ),
                  if (rows[i].badge != null)
                    Container(
                      margin: const EdgeInsets.only(right: 8),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: AppColors.successBg,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(rows[i].badge!,
                          style: t.labelSmall
                              ?.copyWith(color: AppColors.success)),
                    ),
                  Text(rows[i].value,
                      style: t.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: AppColors.primaryDark)),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class Shortcut {
  const Shortcut(this.icon, this.label, {this.path, this.onTap});
  final IconData icon;
  final String label;
  final String? path;
  final VoidCallback? onTap;
}

/// Round icon shortcuts in a 4 column grid.
class ShortcutGrid extends StatelessWidget {
  const ShortcutGrid(this.items, {super.key});
  final List<Shortcut> items;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return SimpleCard(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 6),
      child: Wrap(
        runSpacing: 14,
        children: [
          for (final s in items)
            FractionallySizedBox(
              widthFactor: .25,
              child: InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: s.onTap ?? () => dashGo(context, s.path),
                child: Column(
                  children: [
                    Container(
                      width: 46,
                      height: 46,
                      decoration: BoxDecoration(
                        color: AppColors.tonal,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Icon(s.icon, color: AppColors.primary),
                    ),
                    const SizedBox(height: 6),
                    Text(s.label,
                        textAlign: TextAlign.center,
                        maxLines: 2,
                        style: t.labelSmall?.copyWith(
                            color: AppColors.text,
                            fontWeight: FontWeight.w600)),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Pull-to-refresh page used by the dashboards.
class DashPage extends StatelessWidget {
  const DashPage({super.key, required this.children, required this.onRefresh});
  final List<Widget> children;
  final Future<void> Function() onRefresh;

  @override
  Widget build(BuildContext context) => RefreshIndicator(
        onRefresh: onRefresh,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
          children: children,
        ),
      );
}

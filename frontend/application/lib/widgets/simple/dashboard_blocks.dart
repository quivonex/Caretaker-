// Building blocks for the role dashboards. Each role combines them in its
// own order, so every home page has its own structure while the colours,
// font and card style stay the same.
import 'package:flutter/material.dart' hide Text;

import '../../l10n/tr_text.dart';
import '../../utils/app_colors.dart';
import '../cards/stat_card.dart' show Stat;
import '../navigation/nav_item.dart';
import 'simple_design.dart' show IconTile, SimpleCard, SimpleSectionTitle;

void _go(BuildContext context, String? path) {
  if (path != null) goTo(context, path);
}

/// Three or four key numbers side by side in one card.
class StatStrip extends StatelessWidget {
  const StatStrip(this.stats, {super.key});

  final List<Stat> stats;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return SimpleCard(
      padding: EdgeInsets.zero,
      child: IntrinsicHeight(
        child: Row(
          children: [
            for (var i = 0; i < stats.length; i++) ...[
              if (i > 0) const VerticalDivider(width: 1),
              Expanded(
                child: InkWell(
                  onTap: stats[i].path == null
                      ? null
                      : () => _go(context, stats[i].path),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 8, vertical: 14),
                    child: Column(
                      children: [
                        Icon(stats[i].icon,
                            color: AppColors.primary, size: 22),
                        const SizedBox(height: 6),
                        Text(stats[i].value,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: t.headlineSmall),
                        Text(stats[i].label,
                            textAlign: TextAlign.center,
                            maxLines: 2,
                            style: t.bodySmall?.copyWith(fontSize: 12)),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Progress of one request through its steps (Requested, Approved...).
class StepTracker extends StatelessWidget {
  const StepTracker({
    super.key,
    required this.title,
    required this.subtitle,
    required this.steps,
    required this.current,
    this.path,
  });

  final String title;
  final String subtitle;
  final List<String> steps;

  /// Index of the step reached so far.
  final int current;
  final String? path;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return SimpleCard(
      onTap: path == null ? null : () => _go(context, path),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const IconTile(Icons.route_outlined, size: 40),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: t.titleSmall),
                    Text(subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: t.bodySmall),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              for (var i = 0; i < steps.length; i++) ...[
                if (i > 0)
                  Expanded(
                    child: Container(
                      height: 2,
                      color: i <= current
                          ? AppColors.primary
                          : AppColors.border,
                    ),
                  ),
                Container(
                  width: 22,
                  height: 22,
                  decoration: BoxDecoration(
                    color: i <= current ? AppColors.primary : AppColors.surface,
                    shape: BoxShape.circle,
                    border: Border.all(
                        color: i <= current
                            ? AppColors.primary
                            : AppColors.border,
                        width: 2),
                  ),
                  child: i < current
                      ? const Icon(Icons.check_rounded,
                          size: 14, color: Colors.white)
                      : i == current
                          ? const Icon(Icons.circle,
                              size: 8, color: Colors.white)
                          : null,
                ),
              ],
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              for (var i = 0; i < steps.length; i++)
                Expanded(
                  child: Text(steps[i],
                      textAlign: i == 0
                          ? TextAlign.left
                          : i == steps.length - 1
                              ? TextAlign.right
                              : TextAlign.center,
                      style: t.bodySmall?.copyWith(
                          fontSize: 11,
                          fontWeight:
                              i == current ? FontWeight.w700 : FontWeight.w400,
                          color: i <= current
                              ? AppColors.primaryDeep
                              : AppColors.textSubtle)),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Card with an icon, a headline value, a progress bar, a caption and an
/// optional button.
class ProgressCard extends StatelessWidget {
  const ProgressCard({
    super.key,
    required this.icon,
    required this.title,
    required this.value,
    required this.progress,
    this.caption,
    this.action,
    this.path,
  });

  final IconData icon;
  final String title;
  final String value;

  /// From 0 to 1.
  final double progress;
  final String? caption;
  final String? action;
  final String? path;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return SimpleCard(
      onTap: path == null ? null : () => _go(context, path),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              IconTile(icon, size: 44),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: t.bodySmall),
                    Text(value,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: t.titleMedium),
                  ],
                ),
              ),
              if (action != null && path != null)
                FilledButton(
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(0, 38),
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    textStyle: t.labelLarge?.copyWith(fontSize: 14),
                  ),
                  onPressed: () => _go(context, path),
                  child: Text(action!),
                ),
            ],
          ),
          const SizedBox(height: 14),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: progress.clamp(0.0, 1.0),
              minHeight: 8,
              color: AppColors.primary,
              backgroundColor: AppColors.tonal,
            ),
          ),
          if (caption != null) ...[
            const SizedBox(height: 8),
            Text(caption!, style: t.bodySmall),
          ],
        ],
      ),
    );
  }
}

/// Two amounts side by side (paid and pending) with a split bar.
class MoneyCard extends StatelessWidget {
  const MoneyCard({
    super.key,
    required this.title,
    required this.leftLabel,
    required this.left,
    required this.rightLabel,
    required this.right,
    this.path,
  });

  final String title;
  final String leftLabel;
  final String? left;
  final String rightLabel;
  final String? right;
  final String? path;

  static double _num(String? v) => double.tryParse(v ?? '') ?? 0;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final a = _num(left);
    final b = _num(right);
    final total = a + b;
    Widget side(String label, String? value, Color dot, CrossAxisAlignment x) =>
        Column(
          crossAxisAlignment: x,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.circle, size: 9, color: dot),
                const SizedBox(width: 6),
                Text(label, style: t.bodySmall),
              ],
            ),
            const SizedBox(height: 2),
            Text('₹ ${value ?? '0.00'}', style: t.titleLarge),
          ],
        );
    return SimpleCard(
      onTap: path == null ? null : () => _go(context, path),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(title, style: t.titleSmall),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                  child: side(leftLabel, left, AppColors.primary,
                      CrossAxisAlignment.start)),
              side(rightLabel, right, AppColors.orangeAccent,
                  CrossAxisAlignment.end),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: SizedBox(
              height: 8,
              child: total == 0
                  ? const ColoredBox(color: AppColors.tonal)
                  : Row(
                      children: [
                        if (a > 0)
                          Expanded(
                            flex: (a * 100 / total).round().clamp(1, 100),
                            child: const ColoredBox(color: AppColors.primary),
                          ),
                        if (b > 0)
                          Expanded(
                            flex: (b * 100 / total).round().clamp(1, 100),
                            child:
                                const ColoredBox(color: AppColors.orangeAccent),
                          ),
                      ],
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

/// One row of [AttentionList].
class AttentionItem {
  const AttentionItem(this.icon, this.label, this.count, this.path,
      {this.hint});

  final IconData icon;
  final String label;
  final int count;
  final String path;
  final String? hint;
}

/// Things that need the user, each with a count badge. Rows with nothing
/// to do are shown quietly in grey.
class AttentionList extends StatelessWidget {
  const AttentionList(this.title, this.items, {super.key});

  final String title;
  final List<AttentionItem> items;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SimpleSectionTitle(title),
        SimpleCard(
          padding: EdgeInsets.zero,
          child: Column(
            children: [
              for (var i = 0; i < items.length; i++) ...[
                if (i > 0) const Divider(height: 1, indent: 68),
                InkWell(
                  onTap: () => _go(context, items[i].path),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 12),
                    child: Row(
                      children: [
                        IconTile(items[i].icon, size: 40),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(items[i].label, style: t.titleSmall),
                              if (items[i].hint != null)
                                Text(items[i].hint!, style: t.bodySmall),
                            ],
                          ),
                        ),
                        Container(
                          constraints: const BoxConstraints(minWidth: 32),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: items[i].count > 0
                                ? AppColors.primary
                                : AppColors.fieldFill,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text('${items[i].count}',
                              textAlign: TextAlign.center,
                              style: t.labelLarge?.copyWith(
                                  fontSize: 13,
                                  color: items[i].count > 0
                                      ? Colors.white
                                      : AppColors.textSubtle)),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

/// Average rating as stars, with the number of reviews.
class RatingCard extends StatelessWidget {
  const RatingCard({super.key, required this.average, required this.count, this.path});

  final double? average;
  final int count;
  final String? path;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final avg = average ?? 0;
    return SimpleCard(
      onTap: path == null ? null : () => _go(context, path),
      child: Row(
        children: [
          Text(average == null ? '-' : avg.toStringAsFixed(1),
              style: t.displaySmall?.copyWith(color: AppColors.primaryDeep)),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    for (var i = 1; i <= 5; i++)
                      Icon(
                        avg >= i
                            ? Icons.star_rounded
                            : avg >= i - 0.5
                                ? Icons.star_half_rounded
                                : Icons.star_outline_rounded,
                        color: AppColors.orangeAccent,
                        size: 22,
                      ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                    count == 0
                        ? 'No reviews yet'
                        : 'From $count review${count == 1 ? '' : 's'} by families',
                    style: t.bodySmall),
              ],
            ),
          ),
          const Icon(Icons.chevron_right_rounded, color: AppColors.textSubtle),
        ],
      ),
    );
  }
}

/// Small count tiles, three per row.
class MiniTiles extends StatelessWidget {
  const MiniTiles(this.stats, {super.key});

  final List<Stat> stats;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return LayoutBuilder(builder: (context, c) {
      const gap = 10.0;
      final width = (c.maxWidth - gap * 2) / 3;
      return Wrap(
        spacing: gap,
        runSpacing: gap,
        children: [
          for (final s in stats)
            SizedBox(
              width: width,
              child: SimpleCard(
                onTap: s.path == null ? null : () => _go(context, s.path),
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(s.icon, color: AppColors.primary, size: 20),
                    const SizedBox(height: 8),
                    Text(s.value,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: t.titleMedium),
                    Text(s.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: t.bodySmall?.copyWith(fontSize: 12)),
                  ],
                ),
              ),
            ),
        ],
      );
    });
  }
}

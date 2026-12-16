import 'package:flutter/material.dart';

import '../../utils/app_colors.dart';
import '../navigation/nav_item.dart';
import 'admin_card.dart';
import 'stat_card.dart';

/// Section heading used between dashboard blocks.
class BlockTitle extends StatelessWidget {
  const BlockTitle(this.title, {super.key, this.trailing});

  final String title;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(2, 6, 2, 10),
        child: Row(
          children: [
            Expanded(
              child: Text(title,
                  style: Theme.of(context)
                      .textTheme
                      .titleMedium
                      ?.copyWith(fontWeight: FontWeight.w600)),
            ),
            ?trailing,
          ],
        ),
      );
}

/// One card split into equal cells: icon, big number, label, small caption.
class KpiStrip extends StatelessWidget {
  const KpiStrip(this.stats, {super.key});

  final List<Stat> stats;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    Widget cell(Stat s) => InkWell(
          onTap: s.path == null ? null : () => goTo(context, s.path!),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
            child: Row(
              children: [
                AdminIconTile(s.icon, size: 42, color: s.color),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(s.value,
                            maxLines: 1,
                            style: t.headlineSmall
                                ?.copyWith(fontWeight: FontWeight.w700)),
                      ),
                      Text(s.label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: t.bodyMedium
                              ?.copyWith(fontWeight: FontWeight.w500)),
                      if (s.caption != null)
                        Text(s.caption!,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: t.bodySmall),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );

    return AdminCard(
      padding: EdgeInsets.zero,
      child: LayoutBuilder(builder: (context, box) {
        final perRow = box.maxWidth >= 1100
            ? stats.length
            : box.maxWidth >= 640
                ? 2
                : 1;
        final rows = <List<Stat>>[];
        for (var i = 0; i < stats.length; i += perRow) {
          rows.add(stats.sublist(
              i, i + perRow > stats.length ? stats.length : i + perRow));
        }
        return Column(
          children: [
            for (var r = 0; r < rows.length; r++) ...[
              if (r > 0) const Divider(height: 1),
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (var i = 0; i < perRow; i++) ...[
                      if (i > 0) const VerticalDivider(width: 1),
                      Expanded(
                        child: i < rows[r].length
                            ? cell(rows[r][i])
                            : const SizedBox(),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ],
        );
      }),
    );
  }
}

/// One step of a [PipelineCard].
class Stage {
  const Stage(this.label, this.count, this.icon);

  final String label;
  final int count;
  final IconData icon;
}

/// The life of a care request as connected steps with a count on each.
class PipelineCard extends StatelessWidget {
  const PipelineCard({
    super.key,
    required this.title,
    required this.stages,
    required this.footer,
    this.path,
    this.progress,
  });

  final String title;
  final List<Stage> stages;
  final String footer;
  final String? path;

  /// Share of finished items, 0..1.
  final double? progress;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final busiest = stages.isEmpty
        ? 0
        : stages.map((s) => s.count).reduce((a, b) => a > b ? a : b);
    Widget step(Stage s) {
      final hot = s.count > 0 && s.count == busiest;
      return Column(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: hot ? AppColors.primary : AppColors.tonal,
              shape: BoxShape.circle,
            ),
            child: Icon(s.icon,
                size: 22, color: hot ? Colors.white : AppColors.primaryDark),
          ),
          const SizedBox(height: 8),
          Text('${s.count}',
              style: t.titleLarge?.copyWith(fontWeight: FontWeight.w700)),
          Text(s.label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: t.bodySmall),
        ],
      );
    }

    return AdminCard(
      onTap: path == null ? null : () => goTo(context, path!),
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(title,
                    style: t.titleSmall?.copyWith(fontWeight: FontWeight.w600)),
              ),
              if (path != null)
                const Icon(Icons.chevron_right_rounded,
                    color: AppColors.textSubtle),
            ],
          ),
          const SizedBox(height: 18),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (var i = 0; i < stages.length; i++) ...[
                if (i > 0)
                  Expanded(
                    flex: 1,
                    child: Padding(
                      padding: const EdgeInsets.only(top: 22),
                      child: Container(height: 2, color: AppColors.tonalBorder),
                    ),
                  ),
                Expanded(flex: 3, child: step(stages[i])),
              ],
            ],
          ),
          if (progress != null) ...[
            const SizedBox(height: 18),
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(
                value: progress!.clamp(0, 1),
                minHeight: 8,
              ),
            ),
          ],
          const SizedBox(height: 10),
          Text(footer, style: t.bodySmall),
        ],
      ),
    );
  }
}

/// A row of the "Needs your attention" list.
class Attention {
  const Attention(this.label, this.hint, this.count, this.icon, this.path,
      {this.color = AppColors.primary});

  final String label;
  final String hint;
  final int count;
  final IconData icon;
  final String path;
  final Color color;
}

/// Work waiting for the admin, with a count badge on each row.
class AttentionPanel extends StatelessWidget {
  const AttentionPanel({super.key, required this.title, required this.items});

  final String title;
  final List<Attention> items;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final waiting = items.fold<int>(0, (sum, a) => sum + a.count);
    return AdminCard(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 16, 18, 8),
            child: Row(
              children: [
                Expanded(
                  child: Text(title,
                      style:
                          t.titleSmall?.copyWith(fontWeight: FontWeight.w600)),
                ),
                Text(waiting == 0 ? 'All clear' : '$waiting waiting',
                    style: t.bodySmall?.copyWith(
                        color: waiting == 0
                            ? AppColors.success
                            : AppColors.accentDark,
                        fontWeight: FontWeight.w600)),
              ],
            ),
          ),
          for (var i = 0; i < items.length; i++) ...[
            if (i > 0) const Divider(height: 1, indent: 68),
            InkWell(
              onTap: () => goTo(context, items[i].path),
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                child: Row(
                  children: [
                    AdminIconTile(items[i].icon,
                        size: 38, color: items[i].color),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(items[i].label,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: t.bodyMedium
                                  ?.copyWith(fontWeight: FontWeight.w600)),
                          Text(items[i].hint,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: t.bodySmall),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    _CountBadge(items[i].count),
                  ],
                ),
              ),
            ),
          ],
          const SizedBox(height: 6),
        ],
      ),
    );
  }
}

class _CountBadge extends StatelessWidget {
  const _CountBadge(this.count);

  final int count;

  @override
  Widget build(BuildContext context) => Container(
        constraints: const BoxConstraints(minWidth: 30),
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: count > 0 ? AppColors.primary : AppColors.background,
          borderRadius: BorderRadius.circular(20),
          border: count > 0 ? null : Border.all(color: AppColors.border),
        ),
        child: Text('$count',
            style: TextStyle(
                color: count > 0 ? Colors.white : AppColors.textSubtle,
                fontSize: 12.5,
                fontWeight: FontWeight.w700)),
      );
}

/// Two amounts side by side with a bar showing how much is done.
class MoneyPanel extends StatelessWidget {
  const MoneyPanel({
    super.key,
    required this.title,
    required this.doneLabel,
    required this.done,
    required this.waitingLabel,
    required this.waiting,
    required this.share,
    this.caption,
    this.path,
  });

  final String title;
  final String doneLabel;
  final String done;
  final String waitingLabel;
  final String waiting;

  /// Done share, 0..1.
  final double share;
  final String? caption;
  final String? path;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    Widget side(String label, String value, Color dot, CrossAxisAlignment a) =>
        Column(
          crossAxisAlignment: a,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 8,
                  height: 8,
                  decoration:
                      BoxDecoration(color: dot, shape: BoxShape.circle),
                ),
                const SizedBox(width: 6),
                Text(label, style: t.bodySmall),
              ],
            ),
            const SizedBox(height: 4),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(value,
                  style: t.titleLarge?.copyWith(fontWeight: FontWeight.w700)),
            ),
          ],
        );

    return AdminCard(
      onTap: path == null ? null : () => goTo(context, path!),
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(title,
              style: t.titleSmall?.copyWith(fontWeight: FontWeight.w600)),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                  child: side(doneLabel, done, AppColors.primary,
                      CrossAxisAlignment.start)),
              Expanded(
                  child: side(waitingLabel, waiting, AppColors.accent,
                      CrossAxisAlignment.end)),
            ],
          ),
          const SizedBox(height: 14),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: share.isNaN ? 0 : share.clamp(0, 1),
              minHeight: 8,
              color: AppColors.primary,
              backgroundColor: AppColors.accentContainer,
            ),
          ),
          if (caption != null) ...[
            const SizedBox(height: 10),
            Text(caption!, style: t.bodySmall),
          ],
        ],
      ),
    );
  }
}

/// Icon, title, "x of y" and a thin meter.
class MeterCard extends StatelessWidget {
  const MeterCard({
    super.key,
    required this.icon,
    required this.title,
    required this.value,
    required this.caption,
    required this.share,
    this.path,
  });

  final IconData icon;
  final String title;
  final String value;
  final String caption;
  final double share;
  final String? path;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return AdminCard(
      onTap: path == null ? null : () => goTo(context, path!),
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              AdminIconTile(icon, size: 40),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: t.bodySmall),
                    Text(value,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: t.titleMedium
                            ?.copyWith(fontWeight: FontWeight.w700)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: share.isNaN ? 0 : share.clamp(0, 1),
              minHeight: 6,
            ),
          ),
          const SizedBox(height: 8),
          Text(caption,
              maxLines: 1, overflow: TextOverflow.ellipsis, style: t.bodySmall),
        ],
      ),
    );
  }
}

import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../utils/app_colors.dart';
import '../../utils/helpers.dart';
import '../navigation/nav_item.dart';

/// Dashboard pieces in the "CareTaker showcase" style: KPI cards with
/// trends, the requests line chart, an availability donut, the recent
/// requests table and an activity timeline.

void _open(BuildContext context, String? path) {
  if (path != null) goTo(context, path);
}

const _radius = 16.0;

BoxDecoration showCardDecoration({Color color = AppColors.surface}) =>
    BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(_radius),
      border: Border.all(color: AppColors.border),
      boxShadow: const [
        BoxShadow(
            color: Color(0x0F1E3A8A), blurRadius: 14, offset: Offset(0, 4)),
      ],
    );

/// White rounded card used by every block.
class ShowCard extends StatelessWidget {
  const ShowCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.onTap,
    this.color = AppColors.surface,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
        decoration: showCardDecoration(color: color),
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(_radius),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: Padding(padding: padding, child: child),
          ),
        ),
      );
}

/// Section title with an optional "View all ->" link.
class ShowTitle extends StatelessWidget {
  const ShowTitle(this.text, {super.key, this.link = 'View all', this.path,
      this.onTap});
  final String text;
  final String? link;
  final String? path;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final hasLink = link != null && (path != null || onTap != null);
    return Padding(
      padding: const EdgeInsets.fromLTRB(2, 20, 2, 10),
      child: Row(
        children: [
          Expanded(
            child: Text(text,
                style: t.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800, color: AppColors.text)),
          ),
          if (hasLink)
            InkWell(
              borderRadius: BorderRadius.circular(8),
              onTap: onTap ?? () => _open(context, path),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(link!,
                        style: t.bodySmall?.copyWith(
                            color: AppColors.primary,
                            fontWeight: FontWeight.w700)),
                    const SizedBox(width: 2),
                    const Icon(Icons.arrow_forward_rounded,
                        size: 15, color: AppColors.primary),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Small coloured pill: Ongoing, Upcoming, Active ...
class ShowPill extends StatelessWidget {
  const ShowPill(this.label, {super.key, this.color = AppColors.primary,
      this.outlined = true});
  final String label;
  final Color color;
  final bool outlined;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
        decoration: BoxDecoration(
          color: Color.alphaBlend(color.withValues(alpha: 0.10), Colors.white),
          borderRadius: BorderRadius.circular(999),
          border: outlined
              ? Border.all(color: color.withValues(alpha: 0.45))
              : null,
        ),
        child: Text(label,
            style: TextStyle(
                fontSize: 11.5, fontWeight: FontWeight.w700, color: color)),
      );
}

/// Colour of a status pill: the same colours as the rest of the app.
Color statusColor(String status) => AppColors.status(status.toUpperCase());

class StatusPill extends StatelessWidget {
  const StatusPill(this.status, {super.key});
  final String status;
  @override
  Widget build(BuildContext context) =>
      ShowPill(Fmt.label(status), color: statusColor(status), outlined: false);
}

String timeAgo(String? iso) {
  final d = DateTime.tryParse(iso ?? '')?.toLocal();
  if (d == null) return '';
  final diff = DateTime.now().difference(d);
  if (diff.inMinutes < 1) return 'just now';
  if (diff.inMinutes < 60) return '${diff.inMinutes} min ago';
  if (diff.inHours < 24) return '${diff.inHours} h ago';
  if (diff.inDays < 7) return '${diff.inDays} d ago';
  return Fmt.date(iso) ?? '';
}

String rupees(double v) {
  final whole = v.round().toString();
  if (whole.length <= 3) return '₹$whole';
  final last3 = whole.substring(whole.length - 3);
  var rest = whole.substring(0, whole.length - 3);
  final parts = <String>[];
  while (rest.length > 2) {
    parts.insert(0, rest.substring(rest.length - 2));
    rest = rest.substring(0, rest.length - 2);
  }
  if (rest.isNotEmpty) parts.insert(0, rest);
  return '₹${parts.join(',')},$last3';
}

String initials(String name) {
  final words =
      name.trim().split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
  if (words.isEmpty) return 'U';
  if (words.length == 1) return words.first[0].toUpperCase();
  return '${words.first[0]}${words.last[0]}'.toUpperCase();
}

// ---------------------------------------------------------------------------
// KPI cards with trend
// ---------------------------------------------------------------------------

class TrendKpi {
  const TrendKpi(this.icon, this.label, this.value,
      {required this.color, this.change, this.path});
  final IconData icon;
  final String label;
  final String value;
  final Color color;

  /// Percent change against the period before; null hides the line.
  final double? change;
  final String? path;
}

/// Percent change of [now] against [before].
double? changeOf(num now, num before) {
  if (before == 0) return now == 0 ? 0 : 100;
  return (now - before) / before * 100;
}

class TrendKpiGrid extends StatelessWidget {
  const TrendKpiGrid(this.items, {super.key});
  final List<TrendKpi> items;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (context, c) {
          final cols = c.maxWidth >= 720 ? 4 : 2;
          final w = (c.maxWidth - (cols - 1) * 10) / cols;
          return Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              for (final k in items) SizedBox(width: w, child: _TrendCard(k)),
            ],
          );
        },
      );
}

class _TrendCard extends StatelessWidget {
  const _TrendCard(this.k);
  final TrendKpi k;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final up = (k.change ?? 0) >= 0;
    return ShowCard(
      padding: const EdgeInsets.all(14),
      onTap: k.path == null ? null : () => _open(context, k.path),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration:
                    BoxDecoration(shape: BoxShape.circle, color: k.color),
                child: Icon(k.icon, color: Colors.white, size: 21),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(k.label,
                    maxLines: 2,
                    style: t.bodySmall?.copyWith(
                        color: AppColors.text, fontWeight: FontWeight.w600)),
              ),
            ],
          ),
          const SizedBox(height: 10),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(k.value,
                style: t.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w800, color: AppColors.text)),
          ),
          if (k.change != null) ...[
            const SizedBox(height: 2),
            Row(
              children: [
                Icon(up ? Icons.arrow_upward_rounded : Icons.arrow_downward_rounded,
                    size: 14,
                    color: up ? AppColors.success : AppColors.danger),
                const SizedBox(width: 2),
                Flexible(
                  child: Text(
                    '${k.change!.abs().toStringAsFixed(0)}% vs last 30 days',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: t.bodySmall?.copyWith(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: up ? AppColors.success : AppColors.danger),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Line chart
// ---------------------------------------------------------------------------

/// Counts of [dates] (ISO strings) per bucket over the last [days] days.
/// Returns the points and short date labels.
({List<double> values, List<String> labels}) trendOf(
    Iterable<String> dates, int days,
    {int points = 10}) {
  const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug',
      'Sep', 'Oct', 'Nov', 'Dec'];
  final today = DateTime.now();
  final end = DateTime(today.year, today.month, today.day)
      .add(const Duration(days: 1));
  final n = math.min(points, days);
  final step = days / n;
  final values = List<double>.filled(n, 0);
  final labels = <String>[];
  for (var i = 0; i < n; i++) {
    final d = end.subtract(Duration(hours: ((n - i) * step * 24).round()));
    labels.add('${months[d.month - 1]} ${Fmt.two(d.day)}');
  }
  final start = end.subtract(Duration(days: days));
  for (final raw in dates) {
    final d = DateTime.tryParse(raw)?.toLocal();
    if (d == null || d.isBefore(start) || !d.isBefore(end)) continue;
    final idx = (d.difference(start).inHours / (step * 24)).floor();
    values[idx.clamp(0, n - 1)] += 1;
  }
  return (values: values, labels: labels);
}

/// Line chart card with a "Last 7 / 30 / 90 days" picker.
class LineTrendCard extends StatefulWidget {
  const LineTrendCard({
    super.key,
    required this.title,
    required this.dates,
    this.path,
    this.initialDays = 30,
  });

  final String title;

  /// ISO timestamps; each one counts as 1.
  final List<String> dates;
  final String? path;
  final int initialDays;

  @override
  State<LineTrendCard> createState() => _LineTrendCardState();
}

class _LineTrendCardState extends State<LineTrendCard> {
  late int _days = widget.initialDays;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final data = trendOf(widget.dates, _days);
    final total = data.values.fold<double>(0, (a, b) => a + b);
    return ShowCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Icon(Icons.bar_chart_rounded, color: AppColors.primary),
              const SizedBox(width: 6),
              Expanded(
                child: Text(widget.title,
                    style: t.titleSmall?.copyWith(fontWeight: FontWeight.w800)),
              ),
              Container(
                height: 32,
                padding: const EdgeInsets.symmetric(horizontal: 10),
                decoration: BoxDecoration(
                  color: AppColors.fieldFill,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppColors.border),
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<int>(
                    value: _days,
                    isDense: true,
                    borderRadius: BorderRadius.circular(12),
                    style: t.bodySmall?.copyWith(
                        color: AppColors.text, fontWeight: FontWeight.w600),
                    items: const [
                      DropdownMenuItem(value: 7, child: Text('Last 7 Days')),
                      DropdownMenuItem(value: 30, child: Text('Last 30 Days')),
                      DropdownMenuItem(value: 90, child: Text('Last 90 Days')),
                    ],
                    onChanged: (v) => setState(() => _days = v ?? 30),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text('${total.toInt()} in the last $_days days', style: t.bodySmall),
          const SizedBox(height: 12),
          SizedBox(
            height: 180,
            child: CustomPaint(
              painter: _LinePainter(data.values, data.labels),
              size: Size.infinite,
            ),
          ),
        ],
      ),
    );
  }
}

class _LinePainter extends CustomPainter {
  _LinePainter(this.values, this.labels);
  final List<double> values;
  final List<String> labels;

  static double _niceMax(double v) {
    if (v <= 4) return 4;
    final mag = math.pow(10, (math.log(v) / math.ln10).floor()).toDouble();
    for (final m in [1, 2, 2.5, 5, 10]) {
      if (m * mag >= v) return m * mag;
    }
    return 10 * mag;
  }

  TextPainter _text(String s, double size, Color c) => TextPainter(
        text: TextSpan(text: s, style: TextStyle(fontSize: size, color: c)),
        textDirection: TextDirection.ltr,
      )..layout();

  @override
  void paint(Canvas canvas, Size size) {
    if (values.isEmpty) return;
    const left = 28.0, bottom = 22.0, topPad = 6.0;
    final w = size.width - left - 6;
    final h = size.height - bottom - topPad;
    final maxV = _niceMax(values.reduce(math.max));
    final grid = Paint()
      ..color = AppColors.border
      ..strokeWidth = 1;
    for (var i = 0; i <= 3; i++) {
      final y = topPad + h - h * i / 3;
      canvas.drawLine(Offset(left, y), Offset(left + w, y), grid);
      final v = maxV * i / 3;
      final tp = _text(
          v == v.roundToDouble() ? v.toInt().toString() : v.toStringAsFixed(1),
          10,
          AppColors.textSubtle);
      tp.paint(canvas, Offset(left - tp.width - 6, y - tp.height / 2));
    }
    final dx = values.length == 1 ? 0.0 : w / (values.length - 1);
    final pts = [
      for (var i = 0; i < values.length; i++)
        Offset(left + dx * i, topPad + h - h * values[i] / maxV),
    ];
    final line = Path()..moveTo(pts.first.dx, pts.first.dy);
    for (final p in pts.skip(1)) {
      line.lineTo(p.dx, p.dy);
    }
    final fill = Path.from(line)
      ..lineTo(pts.last.dx, topPad + h)
      ..lineTo(pts.first.dx, topPad + h)
      ..close();
    canvas.drawPath(
      fill,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            AppColors.primary.withValues(alpha: 0.28),
            AppColors.primary.withValues(alpha: 0.02),
          ],
        ).createShader(Rect.fromLTWH(left, topPad, w, h)),
    );
    canvas.drawPath(
      line,
      Paint()
        ..color = AppColors.primary
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.4
        ..strokeJoin = StrokeJoin.round,
    );
    for (final p in pts) {
      canvas.drawCircle(p, 4.2, Paint()..color = Colors.white);
      canvas.drawCircle(p, 3.2, Paint()..color = AppColors.primary);
    }
    // About five date labels along the bottom.
    final every = math.max(1, (labels.length / 5).ceil());
    for (var i = 0; i < labels.length; i += every) {
      final tp = _text(labels[i], 10, AppColors.textMuted);
      var x = pts[i].dx - tp.width / 2;
      x = x.clamp(0, size.width - tp.width).toDouble();
      tp.paint(canvas, Offset(x, size.height - tp.height));
    }
  }

  @override
  bool shouldRepaint(covariant _LinePainter old) =>
      old.values != values || old.labels != labels;
}

// ---------------------------------------------------------------------------
// Donut
// ---------------------------------------------------------------------------

class DonutPart {
  const DonutPart(this.label, this.count, this.color);
  final String label;
  final int count;
  final Color color;
}

/// Ring with the share of the first part in the middle, and a legend.
class DonutCard extends StatelessWidget {
  const DonutCard({super.key, required this.title, required this.parts,
      this.path});
  final String title;
  final List<DonutPart> parts;
  final String? path;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final total = parts.fold<int>(0, (s, p) => s + p.count);
    final pct = total == 0 ? 0 : (parts.first.count * 100 / total).round();
    return ShowCard(
      onTap: path == null ? null : () => _open(context, path),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(title,
              style: t.titleSmall?.copyWith(fontWeight: FontWeight.w800)),
          const SizedBox(height: 14),
          Row(
            children: [
              SizedBox(
                width: 128,
                height: 128,
                child: CustomPaint(
                  painter: _DonutPainter(parts, total),
                  child: Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text('$pct%',
                            style: t.headlineSmall?.copyWith(
                                fontWeight: FontWeight.w800,
                                color: AppColors.text)),
                        Text(parts.first.label,
                            style: t.bodySmall?.copyWith(fontSize: 10.5)),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 18),
              Expanded(
                child: Column(
                  children: [
                    for (final p in parts)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 5),
                        child: Row(
                          children: [
                            Container(
                              width: 10,
                              height: 10,
                              decoration: BoxDecoration(
                                  color: p.color, shape: BoxShape.circle),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                                child: Text(p.label, style: t.bodyMedium)),
                            Text('${p.count}',
                                style: t.bodyMedium?.copyWith(
                                    fontWeight: FontWeight.w800)),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _DonutPainter extends CustomPainter {
  _DonutPainter(this.parts, this.total);
  final List<DonutPart> parts;
  final int total;

  @override
  void paint(Canvas canvas, Size size) {
    const stroke = 16.0;
    final rect = Rect.fromCircle(
        center: size.center(Offset.zero),
        radius: math.min(size.width, size.height) / 2 - stroke / 2);
    final base = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..color = AppColors.border;
    canvas.drawArc(rect, 0, math.pi * 2, false, base);
    if (total == 0) return;
    var start = -math.pi / 2;
    for (final p in parts) {
      if (p.count == 0) continue;
      final sweep = math.pi * 2 * p.count / total;
      canvas.drawArc(
        rect,
        start,
        sweep,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = stroke
          ..color = p.color,
      );
      start += sweep;
    }
  }

  @override
  bool shouldRepaint(covariant _DonutPainter old) => true;
}

// ---------------------------------------------------------------------------
// Recent requests and activity
// ---------------------------------------------------------------------------

class RecentRow {
  const RecentRow({
    required this.patient,
    required this.service,
    required this.status,
    this.assignedTo,
    this.date,
  });
  final String patient;
  final String service;
  final String status;
  final String? assignedTo;
  final String? date;
}

/// Recent care requests: a table on wide screens, a list on phones.
class RecentRequestsCard extends StatelessWidget {
  const RecentRequestsCard({super.key, required this.rows, this.path});
  final List<RecentRow> rows;
  final String? path;

  @override
  Widget build(BuildContext context) {
    if (rows.isEmpty) {
      return const ShowCard(
        child: Padding(
          padding: EdgeInsets.all(12),
          child: Center(
            child: Text('No care requests yet',
                style: TextStyle(color: AppColors.textMuted)),
          ),
        ),
      );
    }
    return LayoutBuilder(
      builder: (context, c) => c.maxWidth >= 640
          ? _table(context)
          : _list(context),
    );
  }

  Widget _table(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final head = t.bodySmall?.copyWith(
        fontWeight: FontWeight.w700, color: AppColors.text);
    final cell = t.bodySmall?.copyWith(color: AppColors.text, fontSize: 12.5);
    TableRow row(List<Widget> cells, {Color? color}) => TableRow(
          decoration: BoxDecoration(
            color: color,
            border: const Border(
                bottom: BorderSide(color: AppColors.border)),
          ),
          children: [
            for (final w in cells)
              Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
                child: Align(alignment: Alignment.centerLeft, child: w),
              ),
          ],
        );
    Text txt(String s, [TextStyle? st]) =>
        Text(s, maxLines: 1, overflow: TextOverflow.ellipsis, style: st ?? cell);
    return ShowCard(
      padding: EdgeInsets.zero,
      onTap: path == null ? null : () => _open(context, path),
      child: Table(
        columnWidths: const {
          0: FixedColumnWidth(44),
          1: FlexColumnWidth(1.4),
          2: FlexColumnWidth(1.3),
          3: FlexColumnWidth(1.1),
          4: FlexColumnWidth(1.2),
          5: FlexColumnWidth(1),
        },
        defaultVerticalAlignment: TableCellVerticalAlignment.middle,
        children: [
          row([
            txt('#', head),
            txt('Patient Name', head),
            txt('Service', head),
            txt('Status', head),
            txt('Assigned To', head),
            txt('Date', head),
          ], color: AppColors.fieldFill),
          for (var i = 0; i < rows.length; i++)
            row([
              txt('${i + 1}'),
              txt(rows[i].patient),
              txt(rows[i].service),
              StatusPill(rows[i].status),
              txt((rows[i].assignedTo ?? '').isEmpty ? '-' : rows[i].assignedTo!),
              txt(rows[i].date ?? '-'),
            ]),
        ],
      ),
    );
  }

  Widget _list(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return ShowCard(
      padding: EdgeInsets.zero,
      onTap: path == null ? null : () => _open(context, path),
      child: Column(
        children: [
          for (var i = 0; i < rows.length; i++) ...[
            if (i > 0) const Divider(height: 1, color: AppColors.border),
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
              child: Row(
                children: [
                  Container(
                    width: 28,
                    height: 28,
                    alignment: Alignment.center,
                    decoration: const BoxDecoration(
                        color: AppColors.tonal, shape: BoxShape.circle),
                    child: Text('${i + 1}',
                        style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            color: AppColors.primaryDark)),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(rows[i].patient,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: t.bodyMedium
                                ?.copyWith(fontWeight: FontWeight.w700)),
                        Text(
                          [
                            rows[i].service,
                            if ((rows[i].assignedTo ?? '').isNotEmpty)
                              rows[i].assignedTo!,
                          ].join(' • '),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: t.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      StatusPill(rows[i].status),
                      if (rows[i].date != null) ...[
                        const SizedBox(height: 4),
                        Text(rows[i].date!,
                            style: t.bodySmall?.copyWith(fontSize: 11)),
                      ],
                    ],
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class ActivityItem {
  const ActivityItem(this.icon, this.color, this.title, this.subtitle,
      this.when);
  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;

  /// ISO time, used for ordering and "5 min ago".
  final String when;
}

/// Vertical timeline of the latest events.
class ActivityTimeline extends StatelessWidget {
  const ActivityTimeline(this.items, {super.key});
  final List<ActivityItem> items;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    if (items.isEmpty) {
      return const ShowCard(
        child: Center(
          child: Text('Nothing new yet',
              style: TextStyle(color: AppColors.textMuted)),
        ),
      );
    }
    return ShowCard(
      child: Column(
        children: [
          for (var i = 0; i < items.length; i++)
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Column(
                    children: [
                      Container(
                        width: 30,
                        height: 30,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: Color.alphaBlend(
                              items[i].color.withValues(alpha: 0.14),
                              Colors.white),
                        ),
                        child: Icon(items[i].icon,
                            size: 16, color: items[i].color),
                      ),
                      if (i < items.length - 1)
                        Expanded(
                          child: Container(
                              width: 2,
                              margin: const EdgeInsets.symmetric(vertical: 2),
                              color: AppColors.border),
                        ),
                    ],
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Padding(
                      padding: EdgeInsets.only(
                          bottom: i < items.length - 1 ? 14 : 0, top: 2),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(items[i].title,
                              style: t.bodyMedium
                                  ?.copyWith(fontWeight: FontWeight.w700)),
                          if (items[i].subtitle.isNotEmpty)
                            Text(items[i].subtitle,
                                style: t.bodySmall
                                    ?.copyWith(color: AppColors.text)),
                          Text(timeAgo(items[i].when),
                              style: t.bodySmall?.copyWith(fontSize: 11)),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}


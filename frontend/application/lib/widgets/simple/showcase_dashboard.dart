import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../utils/app_colors.dart';
import '../../utils/helpers.dart';
import '../common/app_scope.dart';
import 'advanced_dashboard.dart' show dashGo;

/// Dashboard pieces in the "CareTaker showcase" style: a teal hero header
/// with overlapping stat cards, KPI cards with trends, a line chart, a donut,
/// recent tables, an activity timeline, shift and schedule cards, a progress
/// stepper and a quick-action grid.

const _radius = 16.0;

BoxDecoration showCardDecoration({Color color = AppColors.surface}) =>
    BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(_radius),
      border: Border.all(color: AppColors.border),
      boxShadow: const [
        BoxShadow(
            color: Color(0x0F0B4F4B), blurRadius: 14, offset: Offset(0, 4)),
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
              onTap: onTap ?? () => dashGo(context, path),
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
// Page and hero header
// ---------------------------------------------------------------------------

/// Full-width pull-to-refresh page: the [header] touches the edges, the
/// [children] get side padding.
class ShowPage extends StatelessWidget {
  const ShowPage({
    super.key,
    required this.header,
    required this.children,
    required this.onRefresh,
  });

  final Widget header;
  final List<Widget> children;
  final Future<void> Function() onRefresh;

  @override
  Widget build(BuildContext context) => RefreshIndicator(
        onRefresh: onRefresh,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.only(bottom: 28),
          children: [
            header,
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: children,
              ),
            ),
          ],
        ),
      );
}

class HeroStat {
  const HeroStat(this.icon, this.label, this.value,
      {this.color = AppColors.primary, this.path});
  final IconData icon;
  final String label;
  final String value;
  final Color color;
  final String? path;
}

/// Teal header: "Hello, Name 👋", a line below, an avatar or picture on the
/// right, an optional white button, and stat cards hanging off the bottom.
class ShowHeroHeader extends StatelessWidget {
  const ShowHeroHeader({
    super.key,
    required this.subtitle,
    this.stats = const [],
    this.cta,
    this.onCta,
    this.picture,
  });

  final String subtitle;
  final List<HeroStat> stats;
  final String? cta;
  final VoidCallback? onCta;

  /// Shown on the right. Defaults to the user's initials.
  final Widget? picture;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final user = AppScope.of(context).session.user;
    final first = (user?.firstName ?? '').trim();
    final name = first.isNotEmpty ? first : (user?.displayName ?? '');
    final full = (user?.displayName ?? name).trim();
    const overlap = 44.0;

    final top = Padding(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name.isEmpty ? 'Hello 👋' : 'Hello, $name 👋',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: t.headlineSmall?.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                      fontSize: 22),
                ),
                const SizedBox(height: 4),
                Text(subtitle,
                    style: t.bodyMedium?.copyWith(color: Colors.white70)),
                if (cta != null) ...[
                  const SizedBox(height: 14),
                  FilledButton(
                    onPressed: onCta,
                    style: FilledButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: AppColors.primaryDark,
                      minimumSize: const Size(0, 42),
                      padding: const EdgeInsets.symmetric(horizontal: 18),
                      shape: const StadiumBorder(),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(cta!,
                            style:
                                const TextStyle(fontWeight: FontWeight.w800)),
                        const SizedBox(width: 6),
                        const Icon(Icons.arrow_forward_rounded, size: 18),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 12),
          picture ??
              Container(
                width: 64,
                height: 64,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withValues(alpha: 0.18),
                  border: Border.all(color: Colors.white, width: 2.5),
                ),
                child: Text(initials(full),
                    style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                        fontSize: 22)),
              ),
        ],
      ),
    );

    return Stack(
      children: [
        Positioned(
          left: 0,
          right: 0,
          top: 0,
          bottom: stats.isEmpty ? 0 : overlap,
          child: const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [AppColors.primaryDark, AppColors.primary],
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
              ),
              borderRadius: BorderRadius.vertical(bottom: Radius.circular(28)),
            ),
          ),
        ),
        // Soft circles for depth.
        Positioned(
          right: -40,
          top: -30,
          child: Container(
            width: 150,
            height: 150,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.white.withValues(alpha: 0.06),
            ),
          ),
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            top,
            SizedBox(height: stats.isEmpty ? 26 : 20),
            if (stats.isNotEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (var i = 0; i < stats.length; i++) ...[
                      if (i > 0) const SizedBox(width: 8),
                      Expanded(child: _HeroStatCard(stats[i])),
                    ],
                  ],
                ),
              ),
            const SizedBox(height: 4),
          ],
        ),
      ],
    );
  }
}

class _HeroStatCard extends StatelessWidget {
  const _HeroStatCard(this.s);
  final HeroStat s;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return ShowCard(
      padding: const EdgeInsets.fromLTRB(6, 12, 6, 10),
      onTap: s.path == null ? null : () => dashGo(context, s.path),
      child: Column(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Color.alphaBlend(
                  s.color.withValues(alpha: 0.14), Colors.white),
            ),
            child: Icon(s.icon, size: 19, color: s.color),
          ),
          const SizedBox(height: 6),
          Text(s.label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: t.bodySmall?.copyWith(fontSize: 11.5)),
          const SizedBox(height: 2),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(s.value,
                style: t.titleSmall?.copyWith(
                    fontWeight: FontWeight.w800, color: AppColors.text)),
          ),
        ],
      ),
    );
  }
}

/// Picture used on the customer header: a house with a heart.
class CareHomePicture extends StatelessWidget {
  const CareHomePicture({super.key});

  @override
  Widget build(BuildContext context) => SizedBox(
        width: 84,
        height: 84,
        child: Stack(
          alignment: Alignment.center,
          children: [
            Icon(Icons.home_outlined,
                size: 84, color: Colors.white.withValues(alpha: 0.9)),
            const Padding(
              padding: EdgeInsets.only(top: 18),
              child: Icon(Icons.favorite_rounded,
                  size: 30, color: Color(0xFFFFB4A2)),
            ),
          ],
        ),
      );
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
      onTap: k.path == null ? null : () => dashGo(context, k.path),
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
        text: TextSpan(
            text: s,
            style: TextStyle(
                fontFamily: 'PlusJakartaSans', fontSize: size, color: c)),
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
    for (var i = 0; i <= 4; i++) {
      final y = topPad + h - h * i / 4;
      canvas.drawLine(Offset(left, y), Offset(left + w, y), grid);
      final v = maxV * i / 4;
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
      onTap: path == null ? null : () => dashGo(context, path),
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
    final t = Theme.of(context).textTheme;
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
    return ShowCard(
      padding: EdgeInsets.zero,
      onTap: path == null ? null : () => dashGo(context, path),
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

// ---------------------------------------------------------------------------
// Caretaker pieces
// ---------------------------------------------------------------------------

/// "Today's shift" card with one big button.
class ShiftCard extends StatelessWidget {
  const ShiftCard({
    super.key,
    required this.title,
    required this.line,
    this.button,
    this.onPressed,
    this.done = false,
    this.secondary,
    this.onSecondary,
  });

  final String title;
  final String line;
  final String? button;
  final VoidCallback? onPressed;
  final bool done;
  final String? secondary;
  final VoidCallback? onSecondary;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return ShowCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: done ? AppColors.successBg : AppColors.tonal,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                    done
                        ? Icons.event_available_rounded
                        : Icons.calendar_month_rounded,
                    color: done ? AppColors.success : AppColors.primary),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: t.bodyMedium),
                    Text(line,
                        style: t.titleSmall?.copyWith(
                            fontWeight: FontWeight.w800,
                            color: AppColors.text)),
                  ],
                ),
              ),
            ],
          ),
          if (button != null) ...[
            const SizedBox(height: 12),
            FilledButton(
              onPressed: onPressed,
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.success,
                minimumSize: const Size.fromHeight(48),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(button!,
                      style: const TextStyle(
                          fontSize: 16, fontWeight: FontWeight.w800)),
                  const SizedBox(width: 8),
                  Container(
                    width: 22,
                    height: 22,
                    decoration: const BoxDecoration(
                        color: Colors.white, shape: BoxShape.circle),
                    child: const Icon(Icons.arrow_forward_rounded,
                        size: 15, color: AppColors.success),
                  ),
                ],
              ),
            ),
          ],
          if (secondary != null) ...[
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: onSecondary,
              icon: const Icon(Icons.play_arrow_rounded),
              label: Text(secondary!),
            ),
          ],
        ],
      ),
    );
  }
}

/// Tonal banner, e.g. "New job request".
class HighlightBanner extends StatelessWidget {
  const HighlightBanner({
    super.key,
    required this.icon,
    required this.title,
    required this.lines,
    this.onTap,
  });

  final IconData icon;
  final String title;
  final List<String> lines;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return ShowCard(
      color: AppColors.tonal,
      onTap: onTap,
      child: Row(
        children: [
          Icon(icon, size: 34, color: AppColors.primaryDark),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: t.titleSmall?.copyWith(
                        fontWeight: FontWeight.w800, color: AppColors.text)),
                for (final l in lines)
                  Text(l,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: t.bodySmall?.copyWith(color: AppColors.text)),
              ],
            ),
          ),
          const Icon(Icons.chevron_right_rounded,
              color: AppColors.primaryDark, size: 28),
        ],
      ),
    );
  }
}

class ScheduleItem {
  const ScheduleItem(this.time, this.title, this.label, this.color,
      {this.onTap});
  final String time;
  final String title;
  final String label;
  final Color color;
  final VoidCallback? onTap;
}

/// Today's schedule: clock, time, patient and a status pill.
class ScheduleCard extends StatelessWidget {
  const ScheduleCard(this.items, {super.key, this.empty = 'No visits today'});
  final List<ScheduleItem> items;
  final String empty;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    if (items.isEmpty) {
      return ShowCard(
        child: Row(
          children: [
            const Icon(Icons.event_busy_outlined, color: AppColors.textSubtle),
            const SizedBox(width: 10),
            Text(empty, style: t.bodyMedium),
          ],
        ),
      );
    }
    return ShowCard(
      padding: EdgeInsets.zero,
      child: Column(
        children: [
          for (var i = 0; i < items.length; i++) ...[
            if (i > 0) const Divider(height: 1, color: AppColors.border),
            InkWell(
              onTap: items[i].onTap,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                child: Row(
                  children: [
                    Icon(Icons.schedule_rounded,
                        color: items[i].color, size: 24),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(items[i].time,
                              style: t.bodyMedium
                                  ?.copyWith(fontWeight: FontWeight.w800)),
                          Text(items[i].title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: t.bodySmall),
                        ],
                      ),
                    ),
                    ShowPill(items[i].label, color: items[i].color),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Two side-by-side cards: icon, label, value.
class MiniStatRow extends StatelessWidget {
  const MiniStatRow(this.items, {super.key});
  final List<HeroStat> items;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Row(
      children: [
        for (var i = 0; i < items.length; i++) ...[
          if (i > 0) const SizedBox(width: 10),
          Expanded(
            child: ShowCard(
              padding: const EdgeInsets.all(14),
              onTap: items[i].path == null
                  ? null
                  : () => dashGo(context, items[i].path),
              child: Row(
                children: [
                  Icon(items[i].icon, color: items[i].color, size: 30),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(items[i].label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: t.bodySmall),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: Text(items[i].value,
                              style: t.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.text)),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Customer pieces
// ---------------------------------------------------------------------------

/// Step circles joined by lines: done = tick, current = dot, next = grey.
class ProgressStepper extends StatelessWidget {
  const ProgressStepper({
    super.key,
    required this.steps,
    required this.current,
  });
  final List<String> steps;
  final int current;

  @override
  Widget build(BuildContext context) {
    Widget circle(int i) {
      final done = i < current || (i == current && i == steps.length - 1);
      final now = i == current && !done;
      final color = done
          ? AppColors.success
          : now
              ? AppColors.info
              : AppColors.border;
      return Container(
        width: 26,
        height: 26,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: done || now ? color : Colors.white,
          border: Border.all(color: color, width: 2),
          boxShadow: now
              ? [BoxShadow(color: color.withValues(alpha: 0.3), blurRadius: 8)]
              : null,
        ),
        child: done
            ? const Icon(Icons.check_rounded, size: 16, color: Colors.white)
            : now
                ? const Icon(Icons.circle, size: 9, color: Colors.white)
                : null,
      );
    }

    return Column(
      children: [
        Row(
          children: [
            for (var i = 0; i < steps.length; i++) ...[
              circle(i),
              if (i < steps.length - 1)
                Expanded(
                  child: Container(
                    height: 3,
                    color: i < current ? AppColors.success : AppColors.border,
                  ),
                ),
            ],
          ],
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            for (var i = 0; i < steps.length; i++)
              Expanded(
                child: Text(
                  steps[i],
                  textAlign: i == 0
                      ? TextAlign.left
                      : i == steps.length - 1
                          ? TextAlign.right
                          : TextAlign.center,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: i == current ? FontWeight.w800 : FontWeight.w500,
                    color: i <= current ? AppColors.text : AppColors.textSubtle,
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

class QuickItem {
  const QuickItem(this.icon, this.label, this.color, {this.path, this.onTap});
  final IconData icon;
  final String label;
  final Color color;
  final String? path;
  final VoidCallback? onTap;
}

/// Three-column grid of white tiles with a coloured icon.
class QuickActionsGrid extends StatelessWidget {
  const QuickActionsGrid(this.items, {super.key});
  final List<QuickItem> items;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (context, c) {
          final cols = c.maxWidth >= 560 ? 6 : 3;
          final w = (c.maxWidth - (cols - 1) * 10) / cols;
          return Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              for (final q in items)
                SizedBox(
                  width: w,
                  child: ShowCard(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    onTap: q.onTap ?? () => dashGo(context, q.path),
                    child: Column(
                      children: [
                        Icon(q.icon, color: q.color, size: 28),
                        const SizedBox(height: 6),
                        Text(q.label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                                color: AppColors.text)),
                      ],
                    ),
                  ),
                ),
            ],
          );
        },
      );
}

/// Small money tile: icon, amount, label.
class MoneyTile extends StatelessWidget {
  const MoneyTile(this.icon, this.color, this.amount, this.label,
      {super.key, this.onTap});
  final IconData icon;
  final Color color;
  final String amount;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return ShowCard(
      padding: const EdgeInsets.all(12),
      onTap: onTap,
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: Color.alphaBlend(color.withValues(alpha: 0.14), Colors.white),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: color, size: 20),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(amount,
                      style: t.titleSmall?.copyWith(
                          fontWeight: FontWeight.w800, color: AppColors.text)),
                ),
                Text(label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: t.bodySmall?.copyWith(fontSize: 11.5)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

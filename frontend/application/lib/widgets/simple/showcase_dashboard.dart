import 'dart:math' as math;

import 'package:flutter/material.dart' hide Text;

import '../../l10n/tr_text.dart';
import '../../utils/app_colors.dart';
import '../../utils/helpers.dart';
import '../common/app_scope.dart';
import 'advanced_dashboard.dart' show dashGo;
import 'motion.dart';
import 'simple_design.dart' show IconTile;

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
            color: Color(0x0F0A4F49), blurRadius: 14, offset: Offset(0, 4)),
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
  Widget build(BuildContext context) => HoverLift(
        radius: _radius,
        press: onTap != null,
        child: Container(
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
                    fontWeight: FontWeight.w700, color: AppColors.text)),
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

/// Teal header of the design images: "Good morning" and the first name,
/// an optional role chip on the right, an optional white pill button and
/// small see-through stat chips inside the header.
class ShowHeroHeader extends StatelessWidget {
  const ShowHeroHeader({
    super.key,
    required this.subtitle,
    this.stats = const [],
    this.cta,
    this.onCta,
    this.picture,
    this.badge,
  });

  /// Small line under the name (role or a short status).
  final String subtitle;
  final List<HeroStat> stats;
  final String? cta;
  final VoidCallback? onCta;

  /// Optional picture on the right.
  final Widget? picture;

  /// Optional white chip at the top right, e.g. "Team Admin".
  final String? badge;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final user = AppScope.of(context).session.user;
    final first = (user?.firstName ?? '').trim();
    final name = first.isNotEmpty ? first : (user?.displayName ?? '');

    return Container(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [AppColors.primaryDark, AppColors.primary],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(28)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(greetingWord(),
                        style: t.titleLarge?.copyWith(
                            color: Colors.white.withValues(alpha: 0.92),
                            fontWeight: FontWeight.w400)),
                    Text(
                      name.isEmpty ? 'Welcome' : name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: t.headlineMedium?.copyWith(
                          color: Colors.white, fontWeight: FontWeight.w500),
                    ),
                    if (subtitle.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(subtitle,
                          style: t.bodyMedium?.copyWith(
                              color: Colors.white.withValues(alpha: 0.8))),
                    ],
                  ],
                ),
              ),
              if (badge != null)
                Container(
                  margin: const EdgeInsets.only(left: 8, top: 4),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(badge!,
                      style: t.labelMedium
                          ?.copyWith(color: AppColors.primaryDark)),
                ),
              if (picture != null) ...[
                const SizedBox(width: 12),
                picture!,
              ],
            ],
          ),
          if (cta != null) ...[
            const SizedBox(height: 16),
            Align(
              alignment: Alignment.centerLeft,
              child: FilledButton(
                onPressed: onCta,
                style: FilledButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: AppColors.primaryDark,
                  minimumSize: const Size(0, 46),
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  shape: const StadiumBorder(),
                ),
                child: Text(cta!,
                    style: const TextStyle(
                        fontSize: 16, fontWeight: FontWeight.w500)),
              ),
            ),
          ],
          if (stats.isNotEmpty) ...[
            const SizedBox(height: 16),
            Row(
              children: [
                for (var i = 0; i < stats.length; i++) ...[
                  if (i > 0) const SizedBox(width: 8),
                  Expanded(child: FadeInUp(delay: i, child: _HeroStatChip(stats[i]))),
                ],
              ],
            ),
          ],
        ],
      ),
    );
  }
}

/// "Good morning" / "Good afternoon" / "Good evening".
String greetingWord() {
  final h = DateTime.now().hour;
  if (h < 12) return 'Good morning';
  if (h < 17) return 'Good afternoon';
  return 'Good evening';
}

class _HeroStatChip extends StatelessWidget {
  const _HeroStatChip(this.s);
  final HeroStat s;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return HoverLift(
      radius: 12,
      accent: Colors.black,
      child: Material(
      color: Colors.white.withValues(alpha: 0.16),
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: s.path == null ? null : () => dashGo(context, s.path),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 4),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.white.withValues(alpha: 0.22)),
          ),
          child: Column(
            children: [
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(s.value,
                    style: t.titleMedium?.copyWith(
                        color: Colors.white, fontWeight: FontWeight.w500)),
              ),
              const SizedBox(height: 1),
              Text(s.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: t.bodySmall?.copyWith(
                      color: Colors.white.withValues(alpha: 0.88),
                      fontSize: 12)),
            ],
          ),
        ),
      ),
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
                    fontWeight: FontWeight.w700, color: AppColors.text)),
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
                    style: t.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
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
            text: tr(s),
            style: TextStyle(
                fontFamily: 'Roboto', fontSize: size, color: c)),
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
      this.path, this.errorText});
  final String title;
  final List<DonutPart> parts;
  final String? path;
  final String? errorText;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    if (errorText != null) {
      return ShowCard(
        onTap: path == null ? null : () => dashGo(context, path),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(title,
                style: t.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
            const SizedBox(height: 14),
            Center(
              child: Text(errorText!,
                  style: const TextStyle(color: AppColors.textMuted)),
            ),
          ],
        ),
      );
    }
    final total = parts.fold<int>(0, (s, p) => s + p.count);
    final pct = total == 0 ? 0 : (parts.first.count * 100 / total).round();
    return ShowCard(
      onTap: path == null ? null : () => dashGo(context, path),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(title,
              style: t.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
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
                                fontWeight: FontWeight.w700,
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
                                    fontWeight: FontWeight.w700)),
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
  const RecentRequestsCard({super.key, required this.rows, this.path, this.emptyText});
  final List<RecentRow> rows;
  final String? path;
  final String? emptyText;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    if (rows.isEmpty) {
      return ShowCard(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Center(
            child: Text(emptyText ?? 'No care requests yet',
                style: const TextStyle(color: AppColors.textMuted)),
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
                            fontWeight: FontWeight.w700,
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

/// "Today's Shift": title, one big green pill button and a small line.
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

  /// Status, e.g. "Checked in at 09:02" or "Uses GPS and live selfie".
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
              Expanded(
                child: Text(title,
                    style: t.titleLarge?.copyWith(color: AppColors.text)),
              ),
              if (done)
                const ShowPill('Done', color: AppColors.success,
                    outlined: false),
            ],
          ),
          if (button != null) ...[
            const SizedBox(height: 12),
            PulseGlow(
              active: onPressed != null && !done,
              color: AppColors.success,
              child: HoverLift(
                radius: 26,
                accent: AppColors.success,
                child: FilledButton.icon(
                  onPressed: onPressed,
                  icon: const Icon(Icons.fingerprint_rounded, size: 22),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.success,
                    minimumSize: const Size.fromHeight(52),
                    shape: const StadiumBorder(),
                  ),
                  label: Text(button!,
                      style: const TextStyle(
                          fontSize: 18, fontWeight: FontWeight.w500)),
                ),
              ),
            ),
          ],
          const SizedBox(height: 8),
          Text(line,
              textAlign: button == null ? TextAlign.start : TextAlign.center,
              style: t.bodySmall?.copyWith(color: AppColors.text)),
          if (secondary != null) ...[
            const SizedBox(height: 10),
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

/// Teal "New Job Request" card with Accept / Reject pills.
class JobRequestCard extends StatelessWidget {
  const JobRequestCard({
    super.key,
    required this.title,
    required this.lines,
    this.onAccept,
    this.onReject,
    this.onTap,
  });

  final String title;
  final List<String> lines;
  final VoidCallback? onAccept;
  final VoidCallback? onReject;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final bg = Color.alphaBlend(
        Colors.white.withValues(alpha: 0.16), AppColors.primaryDark);
    return Material(
      color: bg,
      borderRadius: BorderRadius.circular(_radius),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(title,
                  style: t.titleLarge?.copyWith(color: Colors.white)),
              const SizedBox(height: 6),
              for (final l in lines)
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Text(l,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: t.bodyMedium?.copyWith(
                          color: Colors.white.withValues(alpha: 0.9))),
                ),
              if (onAccept != null || onReject != null) ...[
                const SizedBox(height: 14),
                Row(
                  children: [
                    if (onAccept != null)
                      Expanded(
                        child: FilledButton(
                          onPressed: onAccept,
                          style: FilledButton.styleFrom(
                            backgroundColor: AppColors.tonal,
                            foregroundColor: AppColors.primaryDeep,
                            minimumSize: const Size.fromHeight(44),
                          ),
                          child: const Text('Accept'),
                        ),
                      ),
                    if (onAccept != null && onReject != null)
                      const SizedBox(width: 10),
                    if (onReject != null)
                      Expanded(
                        child: OutlinedButton(
                          onPressed: onReject,
                          style: OutlinedButton.styleFrom(
                            backgroundColor: Colors.transparent,
                            foregroundColor: Colors.white,
                            side: const BorderSide(color: Colors.white70),
                            minimumSize: const Size.fromHeight(44),
                          ),
                          child: const Text('Reject'),
                        ),
                      ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Kept for screens that still use the plain banner.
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
  Widget build(BuildContext context) =>
      JobRequestCard(title: title, lines: lines, onTap: onTap);
}

/// Pill buttons "Navigate" (filled) and "Call" (outlined).
class NavigateCallRow extends StatelessWidget {
  const NavigateCallRow({super.key, this.onNavigate, this.onCall,
      this.outlinedNavigate = false});
  final VoidCallback? onNavigate;
  final VoidCallback? onCall;

  /// Both buttons outlined (as on the dashboard schedule card).
  final bool outlinedNavigate;

  @override
  Widget build(BuildContext context) {
    final navStyle = outlinedNavigate
        ? OutlinedButton.styleFrom(
            foregroundColor: AppColors.text,
            side: const BorderSide(color: AppColors.text),
            minimumSize: const Size.fromHeight(44))
        : null;
    return Row(
      children: [
        if (onNavigate != null)
          Expanded(
            child: outlinedNavigate
                ? OutlinedButton.icon(
                    style: navStyle,
                    onPressed: onNavigate,
                    icon: const Icon(Icons.navigation_outlined, size: 18),
                    label: const Text('Navigate'),
                  )
                : FilledButton.icon(
                    style: FilledButton.styleFrom(
                        backgroundColor: AppColors.primaryDark,
                        minimumSize: const Size.fromHeight(44)),
                    onPressed: onNavigate,
                    icon: const Icon(Icons.navigation_outlined, size: 18),
                    label: const Text('Navigate'),
                  ),
          ),
        if (onNavigate != null && onCall != null) const SizedBox(width: 10),
        if (onCall != null)
          Expanded(
            child: OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.text,
                  side: const BorderSide(color: AppColors.text),
                  minimumSize: const Size.fromHeight(44)),
              onPressed: onCall,
              icon: const Icon(Icons.call, size: 18),
              label: const Text('Call'),
            ),
          ),
      ],
    );
  }
}

/// "Schedule" card: next visit time in large text, patient, Navigate / Call.
class NextVisitCard extends StatelessWidget {
  const NextVisitCard({
    super.key,
    required this.time,
    required this.title,
    this.label,
    this.labelColor = AppColors.info,
    this.onNavigate,
    this.onCall,
    this.onTap,
  });

  final String time;
  final String title;
  final String? label;
  final Color labelColor;
  final VoidCallback? onNavigate;
  final VoidCallback? onCall;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return ShowCard(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                  child: Text('Schedule',
                      style: t.titleLarge?.copyWith(color: AppColors.text))),
              if (label != null) ShowPill(label!, color: labelColor),
            ],
          ),
          const SizedBox(height: 4),
          Text(time,
              style: t.headlineMedium?.copyWith(
                  color: AppColors.text, fontWeight: FontWeight.w400)),
          Text(title, style: t.bodyMedium),
          if (onNavigate != null || onCall != null) ...[
            const SizedBox(height: 12),
            NavigateCallRow(
                onNavigate: onNavigate, onCall: onCall, outlinedNavigate: true),
          ],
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
                                  ?.copyWith(fontWeight: FontWeight.w700)),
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
            child: FadeInUp(
              delay: i,
              child: ShowCard(
              padding: const EdgeInsets.all(14),
              onTap: items[i].path == null
                  ? null
                  : () => dashGo(context, items[i].path),
              child: Row(
                children: [
                  IconTile(items[i].icon, size: 40, color: items[i].color),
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
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.text)),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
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
      final color = done || now ? AppColors.primary : AppColors.textSubtle;
      return Container(
        width: 26,
        height: 26,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: done ? color : Colors.white,
          border: Border.all(color: color, width: done || now ? 2 : 1.4),
          boxShadow: now
              ? [BoxShadow(color: color.withValues(alpha: 0.3), blurRadius: 8)]
              : null,
        ),
        child: done
            ? const Icon(Icons.check_rounded, size: 16, color: Colors.white)
            : now
                ? const Icon(Icons.circle, size: 9, color: AppColors.primary)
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
                    color: i < current ? AppColors.primary : AppColors.border,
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
                    fontWeight: i == current ? FontWeight.w700 : FontWeight.w500,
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
  const QuickActionsGrid(this.items, {super.key, this.columns = 3});
  final List<QuickItem> items;

  /// Columns on a phone (doubled on wide screens).
  final int columns;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (context, c) {
          final cols = c.maxWidth >= 560 ? columns * 2 : columns;
          final w = (c.maxWidth - (cols - 1) * 10) / cols;
          return Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              for (var i = 0; i < items.length; i++)
                SizedBox(
                  width: w,
                  child: FadeInUp(
                    delay: i,
                    child: _QuickTile(items[i]),
                  ),
                ),
            ],
          );
        },
      );
}

class _QuickTile extends StatelessWidget {
  const _QuickTile(this.q);
  final QuickItem q;

  @override
  Widget build(BuildContext context) => HoverLift(
        radius: _radius,
        accent: q.color,
        child: Material(
          color: Color.alphaBlend(q.color.withValues(alpha: .06), Colors.white),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(_radius),
            side: BorderSide(color: q.color.withValues(alpha: .2)),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: q.onTap ?? () => dashGo(context, q.path),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
              child: Column(
                children: [
                  IconTile(q.icon, size: 40, color: q.color),
                  const SizedBox(height: 6),
                  Text(q.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                          color: AppColors.text)),
                ],
              ),
            ),
          ),
        ),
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
                          fontWeight: FontWeight.w700, color: AppColors.text)),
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


// ---------------------------------------------------------------------------
// Blocks of the design images
// ---------------------------------------------------------------------------

/// Amber "Amount Due" card with a "Pay Now" pill.
class AmountDueCard extends StatelessWidget {
  const AmountDueCard({super.key, required this.amount, this.caption,
      this.onPay});
  final String amount;
  final String? caption;
  final VoidCallback? onPay;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.warningBg,
        borderRadius: BorderRadius.circular(_radius),
        border: Border.all(color: const Color(0xFFFCD98E)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Amount Due',
                    style: t.titleMedium?.copyWith(color: AppColors.text)),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(amount,
                      style: t.headlineMedium?.copyWith(
                          color: AppColors.text, fontWeight: FontWeight.w500)),
                ),
                if (caption != null) Text(caption!, style: t.bodySmall),
              ],
            ),
          ),
          FilledButton(
            onPressed: onPay,
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.primaryDark,
              minimumSize: const Size(0, 46),
              padding: const EdgeInsets.symmetric(horizontal: 20),
            ),
            child: const Text('Pay Now', style: TextStyle(fontSize: 16)),
          ),
        ],
      ),
    );
  }
}

class SimpleKpi {
  const SimpleKpi(this.label, this.value, {this.path, this.icon, this.color});
  final String label;
  final String value;
  final String? path;
  final IconData? icon;
  final Color? color;
}

/// 2 x 2 white cards: label on top, big number below.
class SimpleKpiGrid extends StatelessWidget {
  const SimpleKpiGrid(this.items, {super.key});
  final List<SimpleKpi> items;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        final cols = c.maxWidth >= 720 ? 4 : 2;
        final w = (c.maxWidth - (cols - 1) * 10) / cols;
        return Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            for (var i = 0; i < items.length; i++)
              SizedBox(
                width: w,
                child: FadeInUp(
                  delay: i,
                  child: _KpiTile(items[i],
                      color: items[i].color ??
                          Accents.all[i % Accents.all.length]),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _KpiTile extends StatelessWidget {
  const _KpiTile(this.k, {required this.color});
  final SimpleKpi k;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return HoverLift(
      radius: _radius,
      accent: color,
      press: k.path != null,
      child: Material(
        color: Color.alphaBlend(color.withValues(alpha: .06), Colors.white),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(_radius),
          side: BorderSide(color: color.withValues(alpha: .22)),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: k.path == null ? null : () => dashGo(context, k.path),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                IconTile(k.icon ?? Icons.insights_rounded, color: color),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      TweenAnimationBuilder<double>(
                        tween: Tween(
                            begin: 0, end: double.tryParse(k.value) ?? -1),
                        duration: const Duration(milliseconds: 700),
                        curve: Curves.easeOutCubic,
                        builder: (context, v, _) => FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: Text(
                              v < 0 ? k.value : v.round().toString(),
                              style: t.headlineSmall?.copyWith(
                                  color: color,
                                  fontWeight: FontWeight.w700)),
                        ),
                      ),
                      Text(k.label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: t.bodySmall?.copyWith(
                              color: AppColors.textMuted,
                              fontWeight: FontWeight.w500)),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class ActionRow {
  const ActionRow(this.icon, this.color, this.label,
      {this.count, this.countText, this.path, this.onTap});
  final IconData icon;
  final Color color;
  final String label;
  final int? count;
  final String? countText;
  final String? path;
  final VoidCallback? onTap;
}

/// "Needs Your Action": coloured round icon, label, count and chevron.
class ActionListCard extends StatelessWidget {
  const ActionListCard({super.key, required this.title, required this.rows});
  final String title;
  final List<ActionRow> rows;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return ShowCard(
      padding: const EdgeInsets.fromLTRB(16, 14, 8, 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(title, style: t.titleLarge?.copyWith(color: AppColors.text)),
          const SizedBox(height: 6),
          for (var i = 0; i < rows.length; i++) ...[
            if (i > 0) const Divider(height: 1, indent: 50),
            InkWell(
              borderRadius: BorderRadius.circular(10),
              onTap: rows[i].onTap ?? () => dashGo(context, rows[i].path),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 10),
                child: Row(
                  children: [
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                          color: rows[i].color, shape: BoxShape.circle),
                      child:
                          Icon(rows[i].icon, color: Colors.white, size: 19),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Text(rows[i].label,
                          style: t.bodyLarge?.copyWith(
                              color: AppColors.text,
                              fontWeight: FontWeight.w500)),
                    ),
                    if (rows[i].countText != null)
                      Text(rows[i].countText!,
                          style: t.labelMedium
                              ?.copyWith(color: AppColors.textMuted))
                    else if ((rows[i].count ?? 0) > 0)
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 9, vertical: 2),
                        decoration: BoxDecoration(
                          color: Color.alphaBlend(
                              rows[i].color.withValues(alpha: 0.14),
                              Colors.white),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text('${rows[i].count}',
                            style: t.labelMedium
                                ?.copyWith(color: rows[i].color)),
                      ),
                    const Icon(Icons.chevron_right_rounded,
                        color: AppColors.text),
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

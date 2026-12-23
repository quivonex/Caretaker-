import 'dart:math' as math;

import 'package:flutter/material.dart' hide Text;

import '../../l10n/tr_text.dart';
import '../../utils/app_colors.dart';
import '../../utils/constants.dart';
import '../../utils/helpers.dart';

import '../app_bars/section_header.dart';
import '../common/app_scope.dart';
import '../common/async_view.dart';
import '../navigation/nav_item.dart';
import 'hero_card.dart';
import 'calendar_banner.dart';
import 'stat_card.dart';
import 'dashboard_view.dart' show DashboardData;

/// Premium compact dashboard layout.
class DashboardView extends StatelessWidget {
  const DashboardView({
    super.key,
    required this.load,
    required this.chip,
    required this.title,
  });

  final Future<DashboardData> Function() load;
  final String chip;
  final String title;

  /// Theme-matching gradient colors.
  /// Dark color, card background, light gradient color.
  static final List<(Color, Color, Color)> _tones = [
    (AppColors.primary, AppColors.tonal, AppColors.primaryLight),
    (
    Color.lerp(AppColors.primaryDark, AppColors.primaryLight, 0.55)!,
    AppColors.tonal,
    AppColors.tonalBorder,
    ),
    (AppColors.primaryDark, AppColors.tonal, AppColors.primaryLight),
    (AppColors.primaryLight, AppColors.tonal, AppColors.tonalBorder),
  ];

  // Distinct accent gradients for caretaker statistics only.
  static const List<(Color, Color, Color)> _premiumTones = [
    (Color(0xFF795FA2), Color(0xFFFDFCFE), Color(0xFFB8ADD8)),
    (Color(0xFF265651), Color(0xFFFAFDFD), Color(0xFF65A29A)),
    (Color(0xFF579E95), Color(0xFFFAFDFD), Color(0xFF8DCDC6)),
    (Color(0xFF7F5A3E), Color(0xFFFDFCFB), Color(0xFFB8A267)),
  ];

  /// Builds a compact responsive statistic section.
  Widget _statSection(
      BuildContext context,
      List<Stat> stats, {
        bool premium = false,
      }) {
    if (stats.isEmpty) {
      return const SizedBox.shrink();
    }

    final tones = premium ? _premiumTones : _tones;
    return LayoutBuilder(
      builder: (context, constraints) {
        const spacing = 7.0;

        // Use two columns on very narrow screens.
        final columns =
        constraints.maxWidth >= (premium ? 320 : 300) &&
            (!premium || MediaQuery.textScalerOf(context).scale(1) <= 1.3)
            ? 4
            : 2;

        final tileWidth =
            (constraints.maxWidth - (spacing * (columns - 1))) / columns;

        return Wrap(
          spacing: spacing,
          runSpacing: 8,
          children: [
            for (var i = 0; i < stats.length; i++)
              SizedBox(
                width: tileWidth,
                child: StatCard(
                  stats[i],
                  premium: premium,
                  color: tones[i % tones.length].$1,
                  background: tones[i % tones.length].$2,
                  gradientStart: tones[i % tones.length].$3,
                  onTap: stats[i].path == null
                      ? null
                      : () => goTo(context, stats[i].path!),
                ),
              ),
          ],
        );
      },
    );
  }

  // Color-accent status cards for the caretaker dashboard.
  Widget _statusTile(BuildContext context, Stat stat, {bool profile = false}) {
    final performance = stat.path == '/performance';
    final dark = profile
        ? AppColors.primaryDark
        : performance
        ? const Color(0xFF579E95)
        : const Color(0xFF7F5A3E);
    final light = profile
        ? AppColors.primary
        : performance
        ? const Color(0xFF8DCDC6)
        : const Color(0xFFB8A267);
    final border = profile
        ? const Color(0xFFD9CBE7)
        : performance
        ? const Color(0xFFD6E9E6)
        : const Color(0xFFE2D9CB);
    final label = Text(
      profile
          ? stat.label
          : performance
          ? 'Latest\nperformance'
          : 'Unread\nnotifications',
      style: TextStyle(
        color: AppColors.text,
        fontSize: profile ? 14 : 12,
        height: 1.2,
        fontWeight: FontWeight.w600,
      ),
    );
    final value = Text(
      stat.value,
      textAlign: profile ? TextAlign.end : TextAlign.start,
      style: TextStyle(
        color: dark,
        fontSize: profile ? 14 : 23,
        height: 1.1,
        fontWeight: FontWeight.w700,
      ),
    );
    return _StatusHover(
      enabled: stat.path != null,
      child: Material(
        color: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(15),
          side: BorderSide(color: border),
        ),
        clipBehavior: Clip.antiAlias,
        child: Ink(
          decoration: BoxDecoration(
            gradient: profile
                ? const LinearGradient(
              begin: Alignment.centerLeft,
              end: Alignment.centerRight,
              colors: [Color(0xFFEAE2F2), Color(0xFFEDF6F5)],
            )
                : null,
          ),
          child: InkWell(
            onTap: stat.path == null ? null : () => goTo(context, stat.path!),
            hoverColor: Colors.transparent,
            overlayColor: const WidgetStatePropertyAll<Color>(
              Colors.transparent,
            ),
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: profile ? 54 : 64),
              child: Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: profile ? 10 : 7,
                  vertical: profile ? 10 : 8,
                ),
                child: Row(
                  children: [
                    Container(
                      width: profile ? 35 : 46,
                      height: profile ? 35 : 46,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [light, dark],
                        ),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        profile
                            ? stat.icon
                            : performance
                            ? Icons.north_east_rounded
                            : Icons.notifications_none_rounded,
                        size: profile ? 20 : 30,
                        color: Colors.white,
                      ),
                    ),
                    SizedBox(width: profile ? 9 : 12),
                    if (profile) ...[
                      Expanded(flex: 3, child: label),
                      const SizedBox(width: 8),
                      Flexible(
                        flex: 2,
                        child: Align(
                          alignment: Alignment.centerRight,
                          child: value,
                        ),
                      ),
                      if (stat.path != null)
                        const Icon(
                          Icons.chevron_right_rounded,
                          size: 17,
                          color: AppColors.primaryDark,
                        ),
                    ] else
                      Expanded(
                        child: SizedBox(
                          height: 46,
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                label,
                                const SizedBox(height: 2),
                                value,
                              ],
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _premiumSection(BuildContext context, List<Stat> stats) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _statSection(context, stats.take(4).toList(), premium: true),
        const SizedBox(height: 10),
        _statusTile(context, stats[5], profile: true),
        const SizedBox(height: 8),
        LayoutBuilder(
          builder: (context, constraints) {
            if (constraints.maxWidth < 280 ||
                MediaQuery.textScalerOf(context).scale(1) > 1.3) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _statusTile(context, stats[4]),
                  const SizedBox(height: 8),
                  _statusTile(context, stats[6]),
                ],
              );
            }
            return IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(child: _statusTile(context, stats[4])),
                  const SizedBox(width: 8),
                  Expanded(child: _statusTile(context, stats[6])),
                ],
              ),
            );
          },
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final name = AppScope.of(context).session.user?.displayName ?? '';

    return AsyncView<DashboardData>(
      load: load,
      builder: (context, data, reload) {
        final highlight = data.highlight;
        final usePremium =
            AppScope.of(context).session.role == Roles.caretaker &&
                data.stats.length == 7;
        final primaryStats = data.stats.take(4).toList();
        final more = data.stats.skip(4).toList();

        return RefreshIndicator(
          onRefresh: reload,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(12, 6, 12, 18),
            children: [
              // Existing welcome hero banner.
              HeroCard(
                chip: chip,
                title: title,
                message: 'Welcome, $name',
                useMedicalIllustration: true,
              ),

              SizedBox(height: usePremium ? 10 : 12),

              // Compact elevated hexagon statistics.
              if (usePremium) ...[
                Row(
                  children: [
                    const Icon(
                      Icons.dashboard_customize_outlined,
                      size: 22,
                      color: AppColors.primary,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Overview',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                    ),
                    _DashboardOverviewRefreshButton(onRefresh: reload),
                  ],
                ),
                const SizedBox(height: 8),
                _premiumSection(context, data.stats),
              ] else
                _statSection(context, primaryStats),

              const SizedBox(height: 14),

              // Existing extra dashboard widgets.
              ...data.extra,

              // Existing calendar highlight.
              if (highlight != null) ...[
                const SizedBox(height: 12),

                if (usePremium && highlight.path == '/attendance')
                  _AttendanceShield(
                    title: highlight.label,
                    message: highlight.value,
                    onTap: () => goTo(context, highlight.path!),
                  ),
                if (!(usePremium && highlight.path == '/attendance'))
                  CalendarBanner(
                    title: highlight.label,
                    message: highlight.value,
                    onTap: highlight.path == null
                        ? null
                        : () => goTo(context, highlight.path!),
                  ),
              ],

              // Existing overview section.
              if (!usePremium &&
                  (more.isNotEmpty || data.breakdowns.isNotEmpty))
                SectionHeader(
                  'Overview',
                  icon: Icons.insights_rounded,
                  trailing: IconButton(
                    tooltip: tr('Refresh'),
                    visualDensity: VisualDensity.compact,
                    icon: const Icon(Icons.refresh),
                    onPressed: reload,
                  ),
                ),

              if (!usePremium && more.isNotEmpty) ...[
                _statSection(context, more),
                const SizedBox(height: 12),
              ],

              // Existing backend breakdown charts.
              for (final chart in data.breakdowns)
                Padding(
                  padding: EdgeInsets.only(
                    top:
                    usePremium &&
                        highlight?.path == '/attendance' &&
                        identical(chart, data.breakdowns.first) &&
                        chart.title == 'Assignments by status'
                        ? 20
                        : 0,
                    bottom: 12,
                  ),
                  child:
                  AppScope.of(context).session.role == Roles.caretaker &&
                      chart.title == 'Assignments by status'
                      ? _CaretakerAssignmentBreakdown(chart: chart)
                      : chart,
                ),
            ],
          ),
        );
      },
    );
  }
}

/// Subtle pointer lift without a tinted Material overlay.
class _StatusHover extends StatefulWidget {
  const _StatusHover({required this.enabled, required this.child});
  final bool enabled;
  final Widget child;

  @override
  State<_StatusHover> createState() => _StatusHoverState();
}

class _StatusHoverState extends State<_StatusHover> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: widget.enabled ? (_) => setState(() => _hovered = true) : null,
      onExit: (_) => setState(() => _hovered = false),
      child: AnimatedScale(
        scale: widget.enabled && _hovered ? 1.025 : 1.0,
        duration: const Duration(milliseconds: 150),
        curve: Curves.easeOutCubic,
        child: widget.child,
      ),
    );
  }
}

// Caretaker-only attendance banner; other roles retain CalendarBanner.
class _AttendanceShield extends StatefulWidget {
  const _AttendanceShield({required this.title, required this.message, required this.onTap});
  final String title, message;
  final VoidCallback onTap;
  @override
  State<_AttendanceShield> createState() => _AttendanceShieldState();
}

class _AttendanceShieldState extends State<_AttendanceShield> with SingleTickerProviderStateMixin {
  late final AnimationController _arrow = AnimationController(vsync: this, duration: const Duration(milliseconds: 850));
  bool _buttonHovered = false;
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.of(context).disableAnimations) { _arrow.stop(); _arrow.value = 0; }
    else if (!_arrow.isAnimating) { _arrow.repeat(reverse: true); }
  }
  @override
  void dispose() { _arrow.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext context) {
    final status = widget.message.toLowerCase().trim();
    final color = status == 'checked in' ? const Color(0xFF2F6C65) : status == 'checked out' ? const Color(0xFF62AEA4) : const Color(0xFFAC8B54);
    final badgeBackground = status == 'checked in' ? const Color(0xFFDEEDE5) : status == 'checked out' ? const Color(0xFFE7F2F1) : const Color(0xFFF3EEE5);
    final badgeText = status == 'checked in' ? const Color(0xFF265651) : status == 'checked out' ? const Color(0xFF579E95) : const Color(0xFF694A37);
    return Container(
      decoration: BoxDecoration(borderRadius: BorderRadius.circular(18), boxShadow: const [BoxShadow(color: Color(0x182BAE9F), blurRadius: 10, offset: Offset(0,4))]),
      child: Material(
        color: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18), side: const BorderSide(color: Color(0xFFDED7EA))),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: widget.onTap,
          hoverColor: Colors.transparent,
          child: Stack(children: [
            const Positioned.fill(child: CustomPaint(painter: _AttendancePanelPainter())),
            Padding(padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14), child: Row(children: [
              Expanded(flex: 6, child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                Text(widget.title, style: const TextStyle(color: AppColors.text, fontSize: 15, fontWeight: FontWeight.w600)),
                const SizedBox(height: 6),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(color: badgeBackground, borderRadius: BorderRadius.circular(7)),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    Container(width: 7, height: 7, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
                    const SizedBox(width: 6),
                    Flexible(child: Text(widget.message, style: TextStyle(color: badgeText, fontSize: 11, fontWeight: FontWeight.w500))),
                  ]),
                ),
                const SizedBox(height: 9),
                MouseRegion(
                  onEnter: (_) => setState(() => _buttonHovered = true),
                  onExit: (_) => setState(() => _buttonHovered = false),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(9),
                      gradient: LinearGradient(colors: _buttonHovered
                          ? const [Color(0xFF7DD1C7), Color(0xFF0D726A)]
                          : const [Colors.white, Colors.white]),
                    ),
                    child: OutlinedButton(
                      onPressed: widget.onTap,
                      style: OutlinedButton.styleFrom(
                        backgroundColor: Colors.transparent,
                        foregroundColor: _buttonHovered ? Colors.white : AppColors.primaryDark,
                        side: const BorderSide(color: AppColors.primaryDark, width: 1.8),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(9)),
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                        minimumSize: const Size(0, 44),
                      ),
                      child: Row(mainAxisSize: MainAxisSize.min, children: [
                        const Flexible(child: Text('Open attendance', style: TextStyle(fontSize: 11))),
                        const SizedBox(width: 6),
                        AnimatedBuilder(animation: _arrow, builder: (context, child) => Transform.translate(offset: Offset(3 * _arrow.value, 0), child: child), child: const Icon(Icons.keyboard_double_arrow_right_rounded, size: 16)),
                      ]),
                    ),
                  ),
                ),
              ])),
              Expanded(flex: 4, child: Center(child: FractionallySizedBox(widthFactor: .78, child: AspectRatio(aspectRatio: 1, child: AnimatedBuilder(animation: _arrow, builder: (context, _) => CustomPaint(painter: _AttendanceShieldPainter(phase: Curves.easeInOut.transform(_arrow.value)))))))),
            ])),
          ]),
        ),
      ),
    );
  }
}

class _AttendancePanelPainter extends CustomPainter {
  const _AttendancePanelPainter();
  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(rect, Paint()..shader = const LinearGradient(colors: [Colors.white, Color(0xFFEEF8F6)]).createShader(rect));
    // Layered diagonal panel, widened to center the shield.
    Path panel(double inset) => Path()
      ..moveTo(size.width * (.65 - inset), 0)
      ..lineTo(size.width, 0)
      ..lineTo(size.width, size.height)
      ..lineTo(size.width * (.60 - inset), size.height)
      ..lineTo(size.width * (.70 - inset), size.height * .5)
      ..close();
    canvas.drawPath(panel(.027), Paint()..shader = const LinearGradient(
      colors: [Color(0xFFEAE2F2), Color(0xFFD1CBE7)],
    ).createShader(rect));
    final path = panel(0);
    canvas.drawPath(path, Paint()..shader = const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFFB8ADD8), Color(0xFF0D726A)]).createShader(rect));
  }
  @override
  bool shouldRepaint(covariant _AttendancePanelPainter oldDelegate) => false;
}

class _AttendanceShieldPainter extends CustomPainter {
  const _AttendanceShieldPainter({required this.phase});
  final double phase;
  @override
  void paint(Canvas canvas, Size size) {
    canvas.save(); canvas.scale(size.width / 110, size.height / 110);
    canvas.drawCircle(const Offset(55,55), 52, Paint()..shader = const RadialGradient(
      colors: [Color(0x40FFFFFF), Color(0x00FFFFFF)],
    ).createShader(const Rect.fromLTWH(3,3,104,104)));
    canvas.drawCircle(const Offset(55,55), 47, Paint()..color = const Color(0x35FFFFFF)..style = PaintingStyle.stroke..strokeWidth = 1);
    canvas.translate(5, -3 * phase);
    final shield = Path()..moveTo(55,7)..lineTo(92,23)..lineTo(92,52)..quadraticBezierTo(92,83,55,99)..quadraticBezierTo(18,83,18,52)..lineTo(18,23)..close();
    canvas.drawPath(shield.shift(const Offset(4,5)), Paint()..color = const Color(0x70544270));
    canvas.drawPath(shield, Paint()..shader = const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Colors.white, Color(0xFFD9CBE7)]).createShader(const Rect.fromLTWH(18,7,74,92)));
    canvas.drawPath(shield, Paint()..color = Colors.white..style = PaintingStyle.stroke..strokeWidth = 2);
    final inner = Path()..moveTo(55,17)..lineTo(82,29)..lineTo(82,52)..quadraticBezierTo(82,76,55,89)..quadraticBezierTo(28,76,28,52)..lineTo(28,29)..close();
    canvas.drawPath(inner, Paint()..color = const Color(0xFFEAE2F2));
    canvas.drawPath(inner, Paint()..color = const Color(0xFFD1CBE7)..style = PaintingStyle.stroke..strokeWidth = 1);
    canvas.drawCircle(const Offset(55,43), 13, Paint()..color = const Color(0xFFB8ADD8));
    canvas.drawPath(Path()..moveTo(33,70)..quadraticBezierTo(55,43,77,70)..close(), Paint()..color = const Color(0xFFB8ADD8));
    canvas.drawCircle(const Offset(83,78), 19 + 4 * phase, Paint()..color = const Color(0x55FFFFFF));
    canvas.drawCircle(const Offset(83,78), 19, Paint()..color = Colors.white);
    canvas.drawCircle(const Offset(83,78), 16, Paint()..color = AppColors.primary);
    canvas.drawPath(Path()..moveTo(74,78)..lineTo(81,85)..lineTo(92,71), Paint()..color = Colors.white..style = PaintingStyle.stroke..strokeWidth = 3..strokeCap = StrokeCap.round..strokeJoin = StrokeJoin.round);
    canvas.restore();
  }
  @override
  bool shouldRepaint(covariant _AttendanceShieldPainter oldDelegate) => oldDelegate.phase != phase;
}

// Caretaker-only assignment analytics. Other breakdown cards are unchanged.
class _CaretakerAssignmentBreakdown extends StatelessWidget {
  const _CaretakerAssignmentBreakdown({required this.chart});
  final BreakdownCard chart;

  Color _accent(String status) {
    switch (status.trim().toUpperCase().replaceAll(' ', '_')) {
      case 'ASSIGNED': return const Color(0xFF2BAE9F);
      case 'ACCEPTED': return const Color(0xFF2F6C65);
      case 'IN_PROGRESS': return const Color(0xFF62AEA4);
      case 'COMPLETED': return const Color(0xFF987247);
      default: return AppColors.status(status);
    }
  }

  @override
  Widget build(BuildContext context) {
    final total = chart.counts.values.fold<int>(0, (a, b) => a + b);
    if (total == 0) return _AssignmentEmptyF25(title: chart.title);
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        gradient: total == 0 ? const LinearGradient(
          begin: Alignment.topLeft, end: Alignment.bottomRight,
          colors: [Colors.white, Color(0xFFEEF8F6)],
        ) : null,
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: total == 0 ? const Color(0xFF2BAE9F) : const Color(0xFFDED7EA),
          width: total == 0 ? 1.5 : 1.0,
        ),
        boxShadow: const [BoxShadow(color: Color(0x122BAE9F), blurRadius: 10, offset: Offset(0, 4))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(chart.title, style: const TextStyle(color: AppColors.text, fontSize: 16, fontWeight: FontWeight.w700)),
          const SizedBox(height: 14),
          if (total == 0)
            Row(children: [
              const SizedBox(
                width: 72,
                height: 72,
                child: CustomPaint(
                  painter: _EmptyAssignmentRingPainter(),
                  child: Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text('0', style: TextStyle(color: AppColors.primary, fontSize: 23, fontWeight: FontWeight.w700, height: 1.05)),
                        SizedBox(height: 3),
                        Text('TOTAL', style: TextStyle(color: AppColors.textMuted, fontSize: 9, fontWeight: FontWeight.w600, letterSpacing: .6)),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 14),
              const Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('No assignments yet', style: TextStyle(color: AppColors.text, fontSize: 14, fontWeight: FontWeight.w700)),
                SizedBox(height: 5),
                Text('Assignment statistics will appear here.', style: TextStyle(color: AppColors.textMuted, fontSize: 12)),
              ])),
            ])
          else
            for (final entry in chart.counts.entries)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  Row(children: [
                    Expanded(child: Text(Fmt.label(entry.key), style: const TextStyle(color: AppColors.text, fontSize: 13, fontWeight: FontWeight.w600))),
                    const SizedBox(width: 8),
                    Text('${entry.value} / $total', style: TextStyle(color: _accent(entry.key), fontSize: 12, fontWeight: FontWeight.w700)),
                  ]),
                  const SizedBox(height: 7),
                  Semantics(
                    label: tr('${Fmt.label(entry.key)}: ${entry.value} of $total assignments'),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: Container(
                        height: 10,
                        color: Color.lerp(Colors.white, _accent(entry.key), .16),
                        alignment: Alignment.centerLeft,
                        child: FractionallySizedBox(
                          widthFactor: (entry.value / total).clamp(0.0, 1.0).toDouble(),
                          heightFactor: 1,
                          child: DecoratedBox(decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(8),
                            gradient: LinearGradient(colors: [Color.lerp(Colors.white, _accent(entry.key), .65)!, _accent(entry.key)]),
                          )),
                        ),
                      ),
                    ),
                  ),
                ]),
              ),
        ],
      ),
    );
  }
}

// Decorative segmented ring for the zero-assignment state only.
class _EmptyAssignmentRingPainter extends CustomPainter {
  const _EmptyAssignmentRingPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = size.shortestSide / 2 - 5;
    final bounds = Rect.fromCircle(center: center, radius: radius);
    canvas.drawCircle(center, radius - 4, Paint()..color = Colors.white);
    final paint = Paint()
      ..color = const Color(0xFFD9CBE7)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 7
      ..strokeCap = StrokeCap.round;
    const segments = 12;
    const step = 2 * math.pi / segments;
    for (var i = 0; i < segments; i++) {
      canvas.drawArc(bounds, -math.pi / 2 + i * step, step * .60, false, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _EmptyAssignmentRingPainter oldDelegate) => false;
}

// F2.5: caretaker empty-state only, with a curved header and floating badge.
class _AssignmentEmptyF25 extends StatefulWidget {
  const _AssignmentEmptyF25({required this.title});
  final String title;
  @override
  State<_AssignmentEmptyF25> createState() => _AssignmentEmptyF25State();
}

class _AssignmentEmptyF25State extends State<_AssignmentEmptyF25>
    with SingleTickerProviderStateMixin {
  late final AnimationController _float = AnimationController(
    vsync: this, duration: const Duration(milliseconds: 1800),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.of(context).disableAnimations) {
      _float.stop();
      _float.value = 0;
    } else if (!_float.isAnimating) {
      _float.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _float.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFF2BAE9F), width: 1.3),
        gradient: const LinearGradient(
          begin: Alignment.topLeft, end: Alignment.bottomRight,
          colors: [Colors.white, Color(0xFFEEF8F6)],
        ),
        boxShadow: const [BoxShadow(color: Color(0x242BAE9F),
            blurRadius: 12, offset: Offset(0, 5))],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        CustomPaint(
          painter: const _AssignmentCurvedHeaderPainter(),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 24),
            child: Row(children: [
              Expanded(child: Text(widget.title, style: const TextStyle(
                  color: Colors.white, fontSize: 16, fontWeight: FontWeight.w700))),
              const SizedBox(width: 8),
              const Icon(Icons.bar_chart_rounded, color: Colors.white, size: 22),
            ]),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 3, 14, 12),
          child: Row(children: [
            AnimatedBuilder(animation: _float,
              builder: (context, child) => Transform.translate(
                offset: Offset(0, -2 - 3 * Curves.easeInOut.transform(_float.value)),
                child: child,
              ),
              child: Container(
                width: 72, height: 67,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(23),
                  border: Border.all(color: Colors.white, width: 2.5),
                  gradient: const LinearGradient(begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [Color(0xFFC0B2D8), Color(0xFF0D726A)]),
                  boxShadow: const [BoxShadow(color: Color(0x552BAE9F),
                      blurRadius: 7, offset: Offset(2, 5))],
                ),
                padding: const EdgeInsets.all(5),
                child: CustomPaint(
                  painter: const _AssignmentBadgeWavePainter(),
                  child: const FittedBox(fit: BoxFit.scaleDown,
                      child: Column(mainAxisSize: MainAxisSize.min, children: [
                        Text('0', style: TextStyle(color: Colors.white,
                            fontSize: 29, fontWeight: FontWeight.w700, height: 1.1)),
                        SizedBox(height: 3),
                        Text('TOTAL', style: TextStyle(color: Colors.white,
                            fontSize: 9, fontWeight: FontWeight.w600, letterSpacing: 1)),
                      ])),
                ),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(child: Padding(padding: const EdgeInsets.only(top: 9),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text('No assignments yet', style: TextStyle(color: AppColors.text,
                    fontSize: 14, fontWeight: FontWeight.w700)),
                const SizedBox(height: 5),
                const Text('Assignment statistics will appear here.',
                    style: TextStyle(color: AppColors.textMuted, fontSize: 12)),
                const SizedBox(height: 8),
                Row(children: [
                  Container(width: 40, height: 3, decoration: BoxDecoration(
                      color: AppColors.primary, borderRadius: BorderRadius.circular(2))),
                  const SizedBox(width: 5),
                  Container(width: 18, height: 3, decoration: BoxDecoration(
                      color: const Color(0xFFD1CBE7), borderRadius: BorderRadius.circular(2))),
                ]),
              ]),
            )),
          ]),
        ),
      ]),
    );
  }
}

// Decorative wave header; no assignment data is encoded in the shape.
class _AssignmentCurvedHeaderPainter extends CustomPainter {
  const _AssignmentCurvedHeaderPainter();
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    Path wave(double offset) => Path()
      ..moveTo(0, 0)..lineTo(w, 0)..lineTo(w, h - 16 + offset)
      ..cubicTo(w * .78, h + offset, w * .36, h - 30 + offset, 0, h - 5 + offset)
      ..close();
    canvas.drawPath(wave(5), Paint()..color = const Color(0xFFD9CBE7));
    canvas.drawPath(wave(0), Paint()..shader = const LinearGradient(
      begin: Alignment.centerLeft, end: Alignment.centerRight,
      colors: [Color(0xFF0D726A), Color(0xFF2BAE9F), Color(0xFFB8ADD8)],
    ).createShader(Offset.zero & size));
  }
  @override
  bool shouldRepaint(covariant _AssignmentCurvedHeaderPainter oldDelegate) => false;
}

class _AssignmentBadgeWavePainter extends CustomPainter {
  const _AssignmentBadgeWavePainter();
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    canvas.save();
    canvas.clipRRect(RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(17)));
    canvas.drawPath(Path()..moveTo(0, h * .72)
      ..quadraticBezierTo(w * .5, h * .25, w, h * .72)
      ..lineTo(w, h)..lineTo(0, h)..close(),
        Paint()..color = const Color(0x20FFFFFF));
    canvas.restore();
  }
  @override
  bool shouldRepaint(covariant _AssignmentBadgeWavePainter oldDelegate) => false;
}

class _DashboardOverviewRefreshButton extends StatefulWidget {
  const _DashboardOverviewRefreshButton({required this.onRefresh});

  final Future<void> Function() onRefresh;

  @override
  State<_DashboardOverviewRefreshButton> createState() => _DashboardOverviewRefreshButtonState();
}

class _DashboardOverviewRefreshButtonState extends State<_DashboardOverviewRefreshButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _spin = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 850),
  );
  bool _busy = false;
  bool _pressed = false;
  bool _hovered = false;

  Future<void> _refresh() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _pressed = false;
    });
    if (!MediaQuery.disableAnimationsOf(context)) _spin.repeat();
    try {
      await widget.onRefresh();
    } finally {
      if (mounted) {
        _spin.reset();
        setState(() => _busy = false);
      }
    }
  }

  @override
  void dispose() {
    _spin.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final motionDuration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 130);
    const shape = CircleBorder();
    final label = _busy ? 'Refreshing dashboard' : 'Refresh dashboard';
    return Tooltip(
      message: tr(label),
      excludeFromSemantics: true,
      child: Semantics(
        button: true,
        enabled: !_busy,
        label: tr(label),
        child: AnimatedScale(
          scale: _pressed ? 0.91 : 1,
          duration: motionDuration,
          child: AnimatedContainer(
            duration: motionDuration,
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
              border: Border.all(color: const Color(0xFFBBA9D0), width: 1.2),
              boxShadow: [
                const BoxShadow(
                  color: Color(0xFFBFE2DD),
                  offset: Offset(0, 3),
                  spreadRadius: 0.5,
                ),
                BoxShadow(
                  color: _hovered ? const Color(0x332BAE9F) : const Color(0x142BAE9F),
                  blurRadius: _hovered ? 8 : 4,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: Material(
              type: MaterialType.transparency,
              shape: shape,
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                customBorder: shape,
                onTap: _busy ? null : _refresh,
                onHover: (value) {
                  if (_hovered != value) setState(() => _hovered = value);
                },
                onHighlightChanged: (value) {
                  if (_pressed != value) setState(() => _pressed = value);
                },
                overlayColor: const WidgetStatePropertyAll(Color(0x1A2BAE9F)),
                child: Center(
                  child: RotationTransition(
                    turns: _spin,
                    child: const Icon(
                      Icons.refresh_rounded,
                      size: 21,
                      color: Color(0xFF795FA2),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

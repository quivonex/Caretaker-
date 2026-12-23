import 'package:flutter/material.dart' hide Text;

import '../../l10n/tr_text.dart';
import '../../models/performance/performance_model.dart';
import '../../utils/app_colors.dart';
import '../../utils/helpers.dart';
import '../../widgets/common/status_chip.dart';
import '../../widgets/tables/resource_page.dart';
import '../shared/context_ext.dart';
import '../shared/performance_resources.dart';

const _purple = AppColors.primaryDark;
const _violet = AppColors.primary;
const _muted = AppColors.textMuted;
const _ink = AppColors.text;
const _gradient = LinearGradient(
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
  colors: [AppColors.primaryLight, AppColors.primaryDark],
);

class CaretakerPerformanceScreen extends StatelessWidget {
  const CaretakerPerformanceScreen({super.key});

  @override
  Widget build(BuildContext context) {
    if (!context.isCaretaker) {
      return ResourcePage<PerformanceModel>(config: performanceConfig(context));
    }
    return ResourcePage<PerformanceModel>(
      config: performanceConfig(context,
          detailBuilder: (_, report) => _PerformanceDetails(report: report)),
      headerBuilder: (_, search, onSearch, reload, total, visible, filters) =>
          _PerformanceHeader(search: search, onSearch: onSearch,
              reload: reload, total: total, visible: visible, filters: filters),
      recordBuilder: (_, report, open) => _PerformanceRecord(report: report, open: open),
    );
  }
}

String _date(String value) => Fmt.date(value) ?? value;
String _value(String? value) => value == null || value.trim().isEmpty ? '—' : value;

TextStyle _style(double size, {Color color = _ink, FontWeight weight = FontWeight.w500}) =>
    TextStyle(fontSize: size, color: color, fontWeight: weight, height: 1.25);

BoxDecoration _surface({Color color = Colors.white, Color border = AppColors.tonalBorder,
  Color shadow = const Color(0xFFDDD5E6), double radius = 18, Gradient? gradient}) => BoxDecoration(
  color: gradient == null ? color : null,
  gradient: gradient,
  borderRadius: BorderRadius.circular(radius),
  border: Border.all(color: border),
  boxShadow: [BoxShadow(color: shadow, offset: const Offset(0, 4)),
    const BoxShadow(color: Color(0x142BAE9F), blurRadius: 12, offset: Offset(0, 6))],
);

class _PerformanceHeader extends StatefulWidget {
  const _PerformanceHeader({required this.search, required this.onSearch,
    required this.reload, required this.total, required this.visible, required this.filters});
  final TextEditingController search;
  final VoidCallback onSearch;
  final Future<void> Function() reload;
  final int? total, visible;
  final Widget filters;
  @override
  State<_PerformanceHeader> createState() => _PerformanceHeaderState();
}

class _PerformanceHeaderState extends State<_PerformanceHeader> {
  bool _refreshing = false;
  Future<void> _refresh() async {
    if (_refreshing) return;
    setState(() => _refreshing = true);
    try { await widget.reload(); }
    finally { if (mounted) setState(() => _refreshing = false); }
  }
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      _SplitBanner(total: widget.total),
      const SizedBox(height: 17),
      Row(children: [
        Expanded(child: Container(
          decoration: _surface(radius: 14, shadow: const Color(0xFFE9E3F0)),
          child: TextField(controller: widget.search, onChanged: (_) => widget.onSearch(),
              style: _style(14), decoration: InputDecoration(
                hintText: tr('Search performance'), hintStyle: _style(13, color: AppColors.textSubtle),
                prefixIcon: const Icon(Icons.search_rounded, color: _violet),
                suffixIcon: ValueListenableBuilder<TextEditingValue>(
                    valueListenable: widget.search,
                    builder: (_, value, __) => value.text.isEmpty ? const SizedBox.shrink() :
                    IconButton(tooltip: tr('Clear search'), icon: const Icon(Icons.close_rounded, size: 19),
                        onPressed: () { widget.search.clear(); widget.onSearch(); })),
                filled: true, fillColor: Colors.transparent,
                border: InputBorder.none, enabledBorder: InputBorder.none, focusedBorder: InputBorder.none,
                contentPadding: const EdgeInsets.symmetric(vertical: 14), isDense: true,
              )),
        )),
        const SizedBox(width: 10),
        Container(width: 48, height: 48, decoration: const BoxDecoration(
            shape: BoxShape.circle, color: Color(0xFFF4F0F8),
            border: Border.fromBorderSide(BorderSide(color: Color(0xFFBBA9D0))),
            boxShadow: [BoxShadow(color: Color(0xFFBFE2DD), offset: Offset(0, 4))]),
            child: IconButton(tooltip: tr('Refresh'), onPressed: _refreshing ? null : _refresh,
                icon: _refreshing ? const SizedBox(width: 21, height: 21, child: CircularProgressIndicator(strokeWidth: 2)) :
                const Icon(Icons.refresh_rounded, color: _violet, size: 25))),
      ]),
      const SizedBox(height: 18),
      Row(children: [Expanded(child: Text('Performance history', style: _style(16, weight: FontWeight.w800))),
        if (widget.visible != null) TonalPill('${widget.visible} records')]),
      widget.filters,
      const SizedBox(height: 12),
    ],
  );
}

class _SplitBanner extends StatelessWidget {
  const _SplitBanner({this.total, this.report});
  final int? total;
  final PerformanceModel? report;
  @override
  Widget build(BuildContext context) {
    final p = report;
    return Container(
      decoration: _surface(radius: 22, gradient: const LinearGradient(
          colors: [Colors.white, Color(0xFFEAE2F2)])),
      child: ClipRRect(borderRadius: BorderRadius.circular(22), child: Stack(children: [
        const Positioned.fill(child: CustomPaint(painter: _SplitPainter())),
        Padding(padding: const EdgeInsets.all(17), child: Row(children: [
          Expanded(flex: 6, child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            if (p == null) ...[
              Text('Your Work', style: _style(21, weight: FontWeight.w800)),
              Text('Performance', style: _style(21, color: _purple, weight: FontWeight.w800)),
              const SizedBox(height: 8),
              Text('Track your achievements and work progress.', style: _style(12, color: _muted)),
              if (total != null) ...[const SizedBox(height: 10), TonalPill('$total reports available')],
            ] else ...[
              Text('Performance summary', style: _style(13, color: _purple, weight: FontWeight.w700)),
              const SizedBox(height: 5),
              Text(p.performanceScore, style: _style(34, weight: FontWeight.w900)),
              const SizedBox(height: 5), StatusChip(p.performanceStatus),
              const SizedBox(height: 9),
              Text('${_date(p.periodStart)} – ${_date(p.periodEnd)}', style: _style(11, color: _muted)),
            ],
          ])),
          const SizedBox(width: 8),
          const Expanded(flex: 4, child: Center(child: SizedBox(width: 110, height: 116, child: CustomPaint(painter: _ShieldPainter())))),
        ])),
      ])),
    );
  }
}

class _SplitPainter extends CustomPainter {
  const _SplitPainter();
  @override
  void paint(Canvas canvas, Size s) {
    final back = Path()..moveTo(s.width * .76, 0)..lineTo(s.width, 0)..lineTo(s.width, s.height)..lineTo(s.width * .52, s.height)..close();
    canvas.drawPath(back, Paint()..color = const Color(0xFFD4CAE3));
    final front = Path()..moveTo(s.width * .82, 0)..lineTo(s.width, 0)..lineTo(s.width, s.height)..lineTo(s.width * .61, s.height)..close();
    canvas.drawPath(front, Paint()..shader = _gradient.createShader(Offset.zero & s));
    final ring = Paint()..color = Colors.white.withValues(alpha: .20)..style = PaintingStyle.stroke..strokeWidth = 1.2;
    canvas.drawCircle(Offset(s.width * .81, s.height * .5), 48, ring);
    canvas.drawCircle(Offset(s.width * .81, s.height * .5), 61, ring);
  }
  @override bool shouldRepaint(covariant _SplitPainter oldDelegate) => false;
}

class _ShieldPainter extends CustomPainter {
  const _ShieldPainter();
  @override
  void paint(Canvas canvas, Size s) {
    canvas.save(); canvas.scale(s.width / 110, s.height / 116);
    final outer = Path()..moveTo(55, 9)..lineTo(94, 25)..lineTo(94, 56)
      ..quadraticBezierTo(94, 83, 55, 106)..quadraticBezierTo(16, 83, 16, 56)..lineTo(16, 25)..close();
    canvas.drawShadow(outer, const Color(0xFF392C4E), 7, true);
    canvas.drawPath(outer, Paint()..shader = const LinearGradient(colors: [Colors.white, Color(0xFFB9A9D0)], begin: Alignment.topLeft, end: Alignment.bottomRight).createShader(const Rect.fromLTWH(16, 9, 78, 97)));
    canvas.drawPath(outer, Paint()..color = Colors.white..style = PaintingStyle.stroke..strokeWidth = 1.5);
    final inner = Path()..moveTo(55, 20)..lineTo(83, 32)..lineTo(83, 56)..quadraticBezierTo(83, 76, 55, 93)..quadraticBezierTo(27, 76, 27, 56)..lineTo(27, 32)..close();
    canvas.drawPath(inner, Paint()..shader = _gradient.createShader(const Rect.fromLTWH(27, 20, 56, 73)));
    final star = Path()..moveTo(55, 36)..lineTo(61, 49)..lineTo(76, 51)..lineTo(65, 62)..lineTo(68, 77)..lineTo(55, 70)..lineTo(42, 77)..lineTo(45, 62)..lineTo(34, 51)..lineTo(49, 49)..close();
    canvas.drawPath(star, Paint()..shader = const LinearGradient(colors: [Color(0xFFEBE7D2), Color(0xFFC8B284)], begin: Alignment.topLeft, end: Alignment.bottomRight).createShader(const Rect.fromLTWH(34, 36, 42, 41)));
    canvas.drawPath(star, Paint()..color = const Color(0xFFEBE7D2)..style = PaintingStyle.stroke..strokeWidth = 1);
    final sparkle = Paint()..color = const Color(0xFFD1C497)..strokeWidth = 2..strokeCap = StrokeCap.round;
    canvas.drawLine(const Offset(101, 9), const Offset(101, 21), sparkle); canvas.drawLine(const Offset(95, 15), const Offset(107, 15), sparkle);
    canvas.restore();
  }
  @override bool shouldRepaint(covariant _ShieldPainter oldDelegate) => false;
}

class _PerformanceRecord extends StatelessWidget {
  const _PerformanceRecord({required this.report, required this.open});
  final PerformanceModel report;
  final VoidCallback open;

  static const _capsuleGradient = LinearGradient(
    begin: Alignment.topLeft, end: Alignment.bottomRight,
    colors: [Color(0xFF70588F), Color(0xFFAF9CC9)],
  );

  @override
  Widget build(BuildContext context) {
    final score = double.tryParse(report.performanceScore)
        ?.toStringAsFixed(2) ?? report.performanceScore;
    return Container(
      margin: const EdgeInsets.only(bottom: 15),
      padding: const EdgeInsets.all(9),
      decoration: BoxDecoration(
        gradient: const LinearGradient(begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFFFDFCFE), Color(0xFFECE7F2)]),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFB4A2C7), width: 1.5),
        boxShadow: const [
          BoxShadow(color: Color(0xFFD9D0E3), offset: Offset(0, 4)),
          BoxShadow(color: Color(0x18776191), blurRadius: 10, offset: Offset(0, 5)),
        ],
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(13),
          child: Container(
            decoration: const BoxDecoration(gradient: _capsuleGradient),
            child: Stack(children: [
              const Positioned.fill(child: CustomPaint(painter: _CapsuleShine())),
              Padding(padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  child: Row(children: [
                    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      const Text('PERFORMANCE REPORT', style: TextStyle(
                          color: Color(0xFFE9E1F2), fontSize: 10, letterSpacing: 1.1,
                          fontWeight: FontWeight.w600)),
                      const SizedBox(height: 5),
                      Text('${_date(report.periodStart)} – ${_date(report.periodEnd)}',
                          style: _style(14, color: Colors.white, weight: FontWeight.w800)),
                    ])),
                  ])),
            ]),
          ),
        ),
        const SizedBox(height: 12),
        LayoutBuilder(builder: (context, constraints) {
          final compact = constraints.maxWidth < 270 || MediaQuery.textScalerOf(context).scale(14) > 19;
          final scoreSection = Row(children: [
            Container(width: 48, height: 48, padding: const EdgeInsets.all(5),
                decoration: BoxDecoration(shape: BoxShape.circle,
                    color: const Color(0xFFE4DCEC), border: Border.all(color: Colors.white, width: 2)),
                child: Container(decoration: const BoxDecoration(shape: BoxShape.circle,
                    gradient: _capsuleGradient), child: const Icon(Icons.star_border_rounded,
                    color: Colors.white, size: 25))),
            const SizedBox(width: 8),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Overall score', style: _style(10, color: const Color(0xFF91869D))),
              const SizedBox(height: 3),
              FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft,
                  child: Text(score, style: _style(25, color: _purple, weight: FontWeight.w900))),
            ])),
          ]);
          final statusSection = Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Performance status', style: _style(10, color: const Color(0xFF91869D))),
            const SizedBox(height: 5),
            StatusChip(report.performanceStatus),
          ]);
          return Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
            decoration: BoxDecoration(color: const Color(0xFFF7FCFB),
                borderRadius: BorderRadius.circular(compact ? 18 : 34),
                border: Border.all(color: const Color(0xFFC7BAD5), width: 1.2)),
            child: compact
                ? Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              scoreSection, const Divider(color: Color(0xFFE1DAE8)), statusSection])
                : Row(children: [
              Expanded(child: scoreSection),
              Container(width: 1, height: 40, margin: const EdgeInsets.symmetric(horizontal: 9),
                  color: const Color(0xFFE1DAE8)),
              Expanded(child: statusSection),
            ]),
          );
        }),
        const SizedBox(height: 11),
        OutlinedButton(
          onPressed: open,
          style: OutlinedButton.styleFrom(
              backgroundColor: const Color(0xFFEDF6F5), foregroundColor: _purple,
              side: const BorderSide(color: Color(0xFFC7BAD4), width: 1.2),
              minimumSize: const Size(0, 40),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
          child: const Row(children: [
            SizedBox(width: 20),
            Expanded(child: Text('View Full Report', textAlign: TextAlign.center,
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700))),
            Icon(Icons.arrow_forward_rounded, size: 20),
          ]),
        ),
      ]),
    );
  }
}

class _CapsuleShine extends CustomPainter {
  const _CapsuleShine();
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final path = Path()..moveTo(w * .60, 0)..lineTo(w * .73, 0)
      ..lineTo(w * .57, h)..lineTo(w * .44, h)..close();
    canvas.drawPath(path, Paint()..color = Colors.white.withValues(alpha: .12));
  }
  @override
  bool shouldRepaint(covariant _CapsuleShine oldDelegate) => false;
}

class _PerformanceDetails extends StatelessWidget {
  const _PerformanceDetails({required this.report});
  final PerformanceModel report;
  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
    _SplitBanner(report: report), const SizedBox(height: 15),
    Container(decoration: _surface(color: const Color(0xFFEEE9F4), radius: 13), padding: const EdgeInsets.all(12), child: Row(children: [
      const Icon(Icons.person_outline_rounded, color: _violet), const SizedBox(width: 10),
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('Caretaker', style: _style(11, color: _muted)), Text(_value(report.caretakerEmail), style: _style(13, weight: FontWeight.w700))])),
    ])),
    const SizedBox(height: 22),
    _SegmentedWorkOverview(report: report),
    const SizedBox(height: 22), Text('Feedback & remarks', style: _style(17, weight: FontWeight.w800)), const SizedBox(height: 11),
    _Feedback('Strengths', report.strengths, Icons.verified_outlined, AppColors.success, const Color(0xFFE9F0EF)),
    _Feedback('Improvement areas', report.improvementAreas, Icons.trending_up_rounded, AppColors.warning, const Color(0xFFF3EEE5)),
    _Feedback('Admin remarks', report.adminRemarks, Icons.chat_bubble_outline_rounded, _purple, const Color(0xFFEFEBF4)),
  ]);
}

class _SegmentedWorkOverview extends StatelessWidget {
  const _SegmentedWorkOverview({required this.report});
  final PerformanceModel report;
  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
    const Text('Work overview', style: TextStyle(fontSize: 19, fontWeight: FontWeight.w700, color: Color(0xFF362D3E))),
    const SizedBox(height: 12),
    _MetricPanel(title: 'ASSIGNMENTS', icon: Icons.assignment_outlined, color: const Color(0xFF846C9E), tint: const Color(0xFFE6DFEE), rows: [MapEntry('Total', '${report.totalAssignments}'), MapEntry('Completed', '${report.completedAssignments}'), MapEntry('Cancelled', '${report.cancelledAssignments}')]),
    _MetricPanel(title: 'ATTENDANCE', icon: Icons.access_time_rounded, color: const Color(0xFF73A09A), tint: const Color(0xFFE7F3F1), rows: [MapEntry('Attendance days', '${report.totalAttendanceDays}'), MapEntry('Working hours', report.totalWorkingHours)]),
    _MetricPanel(title: 'RATINGS', icon: Icons.star_border_rounded, color: const Color(0xFF857254), tint: const Color(0xFFE8E3D6), rows: [MapEntry('Average rating', report.averageRating), MapEntry('Total ratings', '${report.totalRatings}')]),
  ]);
}

class _MetricPanel extends StatelessWidget {
  const _MetricPanel({required this.title, required this.icon, required this.color, required this.tint, required this.rows});
  final String title;
  final IconData icon;
  final Color color, tint;
  final List<MapEntry<String,String>> rows;
  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(bottom: 13),
    decoration: BoxDecoration(color: const Color(0xFFFCFDFD), borderRadius: BorderRadius.circular(17), border: Border.all(color: color.withValues(alpha: .55), width: 1.5), boxShadow: [BoxShadow(color: color.withValues(alpha: .13), offset: const Offset(0,4))]),
    child: ClipRRect(borderRadius: BorderRadius.circular(16), child: IntrinsicHeight(child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Container(width: 84, color: tint, padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 12), child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
        Container(width: 54, height: 54, padding: const EdgeInsets.all(6), decoration: const BoxDecoration(color: Color(0x99FFFFFF), shape: BoxShape.circle), child: Container(decoration: BoxDecoration(color: tint, shape: BoxShape.circle, border: Border.all(color: Colors.white)), child: Icon(icon, color: color, size: 25))),
        const SizedBox(height: 9), Text(title, textAlign: TextAlign.center, style: TextStyle(color: color, fontSize: 8, fontWeight: FontWeight.w800)),
      ])),
      Expanded(child: Padding(padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8), child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
        for (var i=0; i<rows.length; i++) ...[
          Padding(padding: const EdgeInsets.symmetric(vertical: 5), child: Row(children: [Expanded(child: Text(rows[i].key, style: const TextStyle(fontSize: 13, color: Color(0xFF726979)))), const SizedBox(width: 8), Flexible(child: Text(rows[i].value, textAlign: TextAlign.end, style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: color)))])),
          if (i<rows.length-1) const Divider(height: 1, color: Color(0xFFEAE6EE)),
        ],
      ]))),
    ]))),
  );
}

class _Feedback extends StatelessWidget {
  const _Feedback(this.label, this.value, this.icon, this.color, this.background);
  final String label;
  final String? value;
  final IconData icon;
  final Color color, background;
  @override Widget build(BuildContext context) => Container(margin: const EdgeInsets.only(bottom: 13), padding: const EdgeInsets.all(13), decoration: _surface(color: background, border: color.withValues(alpha: .16), shadow: color.withValues(alpha: .14), radius: 15), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Row(children: [Icon(icon, color: color, size: 21), const SizedBox(width: 8), Expanded(child: Text(label, style: _style(14, color: color, weight: FontWeight.w800)))]), const SizedBox(height: 8), Text(_value(value), style: _style(13, color: _muted))]));
}

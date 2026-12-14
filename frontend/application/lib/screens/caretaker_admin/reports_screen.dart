import 'package:flutter/material.dart';

import '../../api/api_exception.dart';
import '../../models/reports/report_model.dart';
import '../../utils/app_colors.dart';
import '../../utils/constants.dart';
import '../../utils/helpers.dart';
import '../../widgets/common/filter_pill.dart';
import '../../widgets/loaders/state_views.dart';
import '../../widgets/tables/resource_config.dart';
import '../../widgets/tables/resource_detail.dart';
import '../shared/report_resources.dart';
import '../shared/context_ext.dart';

class AdminReportsScreen extends StatefulWidget {
  const AdminReportsScreen({super.key});

  @override
  State<AdminReportsScreen> createState() => _AdminReportsScreenState();
}

class _AdminReportsScreenState extends State<AdminReportsScreen> {
  static const _navy = Color(0xFF22414B);
  static const _blue = Color(0xFF587F87);
  static const _gold = Color(0xFFB7AA8E);
  late final ResourceConfig<ReportModel> _config;
  late Loader<ReportModel> _loader;
  final _search = TextEditingController();
  List<ReportModel>? _items;
  String? _error;
  String? _filter;
  String? _value;
  int? _total;
  DateTimeRange? _selectedRange;
  int _request = 0;
  bool _initialized = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialized) return;
    _initialized = true;
    _config = reportConfig(context);
    _loader = _config.load;
    _reload();
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _reload() async {
    final request = ++_request;
    setState(() { _items = null; _error = null; });
    try {
      final items = await _loader();
      if (!mounted || request != _request) return;
      setState(() {
        _items = items;
        if (_filter == null) _total = items.length;
      });
      if (_filter != null) {
        try {
          final all = await _config.load();
          if (mounted && request == _request) {
            setState(() => _total = all.length);
          }
        } catch (_) {
          if (mounted && request == _request) setState(() => _total = null);
        }
      }
    } catch (e) {
      if (!mounted || request != _request) return;
      setState(() => _error = e is ApiException ? e.message : 'Something went wrong.');
    }
  }

  List<ReportModel> get _filtered {
    final query = _search.text.trim().toLowerCase();
    return (_items ?? <ReportModel>[]).where((c) {
      return <String>['${c.id}', _config.titleOf(c), _config.subtitleOf?.call(c) ?? '',
        for (final f in _config.fields) f.value(c) ?? '']
          .join(' ').toLowerCase().contains(query);
    }).toList();
  }

  void _clear() {
    _filter = null; _value = null; _loader = _config.load;
    _reload();
  }

  Future<void> _pick(String filter) async {
    final values = Choices.reportType;
    final selected = await showDialog<String>(
      context: context,
      builder: (dialog) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        clipBehavior: Clip.antiAlias,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 400),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: const BoxDecoration(gradient: LinearGradient(colors: [Color(0xFF3C717D), _navy])),
              child: Row(children: [
                const Icon(Icons.bar_chart_rounded, color: Colors.white),
                const SizedBox(width: 12),
                Expanded(child: Text('Select $filter', style: const TextStyle(color: Colors.white, fontSize: 19, fontWeight: FontWeight.w700))),
                IconButton(onPressed: () => Navigator.pop(dialog), icon: const Icon(Icons.close, color: Colors.white)),
              ]),
            ),
            Flexible(child: SingleChildScrollView(padding: const EdgeInsets.all(14), child: Column(children: [
              for (final v in values)
                Padding(padding: const EdgeInsets.only(bottom: 8), child: Material(
                  color: _filter == filter && _value == v ? const Color(0xFFE0EAEC) : const Color(0xFFF6F9FA),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: const BorderSide(color: Color(0xFFC9D5D9))),
                  child: ListTile(
                    leading: Icon(_filter == filter && _value == v ? Icons.check_circle_rounded : Icons.radio_button_unchecked, color: _blue),
                    title: Text(Fmt.label(v), style: const TextStyle(color: _navy, fontWeight: FontWeight.w600)),
                    trailing: const Icon(Icons.chevron_right, color: _navy),
                    onTap: () => Navigator.pop(dialog, v),
                  ),
                )),
            ]))),
          ]),
        ),
      ),
    );
    if (!mounted || selected == null) return;
    final api = context.services.reports;
    _filter = filter;
    _value = selected;
    _loader = () => api.byType(selected);
    await _reload();
  }

  Future<void> _myReports() async {
    final api = context.services.reports;
    _filter = 'My reports';
    _value = null;
    _loader = api.mine;
    await _reload();
  }

  Future<void> _pickDates() async {
    final range = await showReportRangeDialog(
      context,
      initialRange: _filter == 'Date range' ? _selectedRange : null,
    );
    if (!mounted || range == null) return;
    final api = context.services.reports;
    final start = Fmt.apiDate(range.start);
    final end = Fmt.apiDate(range.end);
    _selectedRange = range;
    _filter = 'Date range';
    _value = '${range.start.day}/${range.start.month} – ${range.end.day}/${range.end.month}';
    _loader = () => api.byDate(start, end);
    await _reload();
  }

  Future<void> _open(ReportModel item) async {
    var changedBefore = false;
    try {
      changedBefore = await _config.onOpen?.call(item) ?? false;
    } catch (_) {
      // The existing details screen can still be opened.
    }
    if (!mounted) return;
    final detailConfig = reportConfig(context);
    final changed = await Navigator.push<bool>(
      context,
      MaterialPageRoute<bool>(
        builder: (_) => ResourceDetailScreen<ReportModel>(
          config: detailConfig,
          item: item,
        ),
      ),
    );
    if (mounted && (changed == true || changedBefore)) _reload();
  }

  Widget _banner() => Container(
    decoration: BoxDecoration(borderRadius: BorderRadius.circular(20), border: Border.all(color: _blue, width: 2.2), boxShadow: const [BoxShadow(color: Color(0x3322414B), blurRadius: 18, offset: Offset(0, 8)), BoxShadow(color: Color(0x18326370), blurRadius: 5, offset: Offset(0, 2))]),
    child: ClipRRect(borderRadius: BorderRadius.circular(18), child: Stack(children: [
      Positioned.fill(child: CustomPaint(painter: _ReportBannerPainter())),
      Padding(padding: const EdgeInsets.fromLTRB(14, 12, 10, 12), child: Row(children: [
        Expanded(flex: 6, child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Container(padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4), decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20), border: Border.all(color: const Color(0xFFB9C9CC))), child: const Text('BUSINESS INSIGHTS', style: TextStyle(color: _navy, fontSize: 10, fontWeight: FontWeight.w800))),
          const SizedBox(height: 6),
          const FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: Text('Reports', style: TextStyle(color: _navy, fontSize: 26, fontWeight: FontWeight.w800))),
          const SizedBox(height: 4),
          Container(width: 36, height: 3, decoration: BoxDecoration(color: _gold, borderRadius: BorderRadius.circular(4))),
          const SizedBox(height: 5),
          const Text('Analyze, track and manage\nyour business insights.', style: TextStyle(color: Color(0xFF556569), fontSize: 12, height: 1.3)),
          const SizedBox(height: 8),
          Container(padding: const EdgeInsets.all(5), decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(10), boxShadow: const [BoxShadow(color: Color(0x2222414B), blurRadius: 6, offset: Offset(0, 3))]), child: FittedBox(fit: BoxFit.scaleDown, child: Row(mainAxisSize: MainAxisSize.min, children: [
            const Icon(Icons.bar_chart_rounded, size: 17, color: _navy), const SizedBox(width: 5),
            const Text('Total Reports', style: TextStyle(color: _navy, fontSize: 11, fontWeight: FontWeight.w700)), const SizedBox(width: 7),
            Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3), decoration: BoxDecoration(borderRadius: BorderRadius.circular(6), gradient: const LinearGradient(colors: [Color(0xFFE3DBC2), _gold])), child: Text(_total?.toString() ?? '—', style: const TextStyle(color: _navy, fontSize: 16, fontWeight: FontWeight.w800))),
          ]))),
        ])),
        const Expanded(flex: 4, child: SizedBox(height: 125, child: CustomPaint(painter: _ReportArtPainter()))),
      ])),
      Positioned.fill(child: IgnorePointer(child: Container(margin: const EdgeInsets.all(2), decoration: BoxDecoration(borderRadius: BorderRadius.circular(16), border: Border.all(color: Colors.white, width: 1.5))))),
    ])),
  );

  Widget _searchBar() => SearchFilterBar(
    controller: _search, hintText: 'Search reports...',
    onChanged: (_) => setState(() {}), onRefresh: _reload,
    options: [
    SearchFilterOption(label: 'All', activeLabel: 'All', selected: _filter == null, onTap: _clear),
    SearchFilterOption(label: 'My reports', activeLabel: 'My reports', selected: _filter == 'My reports', onTap: _myReports),
    SearchFilterOption(label: 'Type', activeLabel: _filter == 'Type' ? Fmt.label(_value) : 'Type', selected: _filter == 'Type', onTap: () => _pick('Type')),
    SearchFilterOption(label: 'Date range', activeLabel: _filter == 'Date range' ? (_value ?? 'Date range') : 'Date range', selected: _filter == 'Date range', onTap: _pickDates),
    ],
  );

  Widget _button(String label, IconData icon, VoidCallback onTap) {
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(12),
      child: Ink(
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFF3C717D), _navy],
          ),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: _blue, width: 1.5),
          boxShadow: const [
            BoxShadow(color: Color(0x3322414B), blurRadius: 7,
                offset: Offset(0, 3)),
          ],
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: Container(
            margin: const EdgeInsets.all(2),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(9),
              border: Border.all(color: Colors.white),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, color: Colors.white, size: 17),
                const SizedBox(width: 6),
                Text(label, style: const TextStyle(color: Colors.white,
                    fontSize: 12, fontWeight: FontWeight.w700)),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _dateTile(String label, String value, IconData icon) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: const Color(0xFFF4F7F8),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFC9D5D9)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: _blue, size: 19),
          const SizedBox(height: 6),
          Text(label, style: const TextStyle(color: Color(0xFF728184), fontSize: 11)),
          const SizedBox(height: 3),
          Text(value, style: const TextStyle(color: _navy, fontSize: 13, fontWeight: FontWeight.w700)),
        ],
      ),
    );
  }

  Widget _card(ReportModel item) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(color: const Color(0xFFB9C9CD)),
        boxShadow: const [BoxShadow(color: Color(0x2222414B), blurRadius: 12, offset: Offset(0, 5))],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: const BoxDecoration(
                gradient: LinearGradient(colors: [Color(0xFFF4F8F9), Color(0xFFD9E4E7)]),
                border: Border(bottom: BorderSide(color: Color(0xFFC9D5D9))),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(11),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(colors: [Color(0xFF3C717D), _navy]),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.white),
                    ),
                    child: const Icon(Icons.pie_chart_outline_rounded, color: Colors.white, size: 25),
                  ),
                  const SizedBox(width: 10),
                  Expanded(child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(item.title, style: const TextStyle(color: _navy, fontSize: 17, fontWeight: FontWeight.w800)),
                      const SizedBox(height: 3),
                      Text('Report type: ${Fmt.label(item.reportType)}', style: const TextStyle(color: Color(0xFF556569), fontSize: 12)),
                    ],
                  )),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: _dateTile('From date', Fmt.date(item.dateFrom) ?? '—', Icons.calendar_today_outlined)),
                      const SizedBox(width: 8),
                      Expanded(child: _dateTile('Generated on', Fmt.dateTime(item.createdAt) ?? '—', Icons.access_time_rounded)),
                    ],
                  ),
                  if (item.dateTo != null) ...[
                    const SizedBox(height: 8),
                    Align(alignment: Alignment.centerLeft, child: Text('To: ${Fmt.date(item.dateTo) ?? '—'}', style: const TextStyle(color: Color(0xFF556569), fontSize: 12))),
                  ],
                  const Divider(height: 20, color: Color(0xFFE0E7E9)),
                  Row(children: [
                    const Spacer(),
                    TextButton.icon(
                      onPressed: () => _open(item),
                      style: TextButton.styleFrom(foregroundColor: _navy, padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4)),
                      icon: const Icon(Icons.arrow_forward_rounded, size: 17),
                      label: const Text('View details', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                    ),
                  ]),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _generate() async {
    final changed = await showGenerateReportDialog(context);
    if (mounted && changed) await _reload();
  }

  @override
  Widget build(BuildContext context) {
    final items = _filtered;
    return Stack(children: [Positioned.fill(child: RefreshIndicator(onRefresh: _reload, child: ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 88),
      children: [
        _banner(), const SizedBox(height: 16),
        _searchBar(), const SizedBox(height: 15),
        Container(padding: const EdgeInsets.all(12), decoration: BoxDecoration(color: const Color(0xFFEBF1F2), borderRadius: BorderRadius.circular(12), border: Border.all(color: _blue)), child: Row(children: [const Icon(Icons.bar_chart_rounded, color: _navy), const SizedBox(width: 8), const Expanded(child: Text('Report Records', style: TextStyle(color: _navy, fontWeight: FontWeight.w700))), if (_items != null) Text('${items.length} ${items.length == 1 ? 'record' : 'records'}', style: const TextStyle(color: _navy, fontSize: 12))])),
        const SizedBox(height: 12),
        if (_error != null) StateCard(icon: Icons.wifi_off_rounded, title: 'Reports could not load', message: _error, onAction: _reload, isError: true)
        else if (_items == null) const Padding(padding: EdgeInsets.symmetric(vertical: 40), child: LoadingView())
        else if (items.isEmpty) StateCard(icon: Icons.bar_chart_rounded, title: _search.text.trim().isEmpty ? 'No reports generated.' : 'No matching reports.')
          else ...items.map(_card),
      ],
    ))), Positioned(right: 16, bottom: 12, child: _button('Generate report', Icons.add_chart, _generate)),]);
  }
}

class _ReportBannerPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(rect, Paint()..shader = const LinearGradient(colors: [Colors.white, Color(0xFFD1DEE1)]).createShader(rect));
    final w = size.width, h = size.height;
    final edge = Path()..moveTo(w * .69, 0)..quadraticBezierTo(w * .54, h * .55, w * .60, h);
    final right = Path.from(edge)..lineTo(w, h)..lineTo(w, 0)..close();
    canvas.drawPath(right, Paint()..shader = const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFF467580), Color(0xFF192E35)]).createShader(rect));
    canvas.drawPath(edge, Paint()..color = const Color(0xFFB7AA8E)..style = PaintingStyle.stroke..strokeWidth = 4);
    final wave = Path()..moveTo(w * .49, h)..quadraticBezierTo(w * .77, h * .72, w, h * .84)..lineTo(w, h)..close();
    canvas.drawPath(wave, Paint()..color = const Color(0xFF527F89));
    final shine = Path()..moveTo(w * .72, 0)..lineTo(w * .87, 0)
      ..lineTo(w * .64, h)..lineTo(w * .51, h)..close();
    canvas.save();
    canvas.clipPath(right);
    canvas.drawPath(shine, Paint()..color = const Color(0x22FFFFFF));
    canvas.restore();
  }
  @override
  bool shouldRepaint(covariant _ReportBannerPainter oldDelegate) => false;
}

class _ReportArtPainter extends CustomPainter {
  const _ReportArtPainter();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    final scale = size.width / 110 < size.height / 125
        ? size.width / 110 : size.height / 125;
    canvas.translate((size.width - 110 * scale) / 2,
        (size.height - 125 * scale) / 2);
    canvas.scale(scale);
    final paper = RRect.fromRectAndRadius(
      const Rect.fromLTWH(12, 12, 76, 99), const Radius.circular(8),
    );
    canvas.drawRRect(paper.shift(const Offset(7, 4)), Paint()..color = const Color(0xFFA8BDC2));
    canvas.drawRRect(paper, Paint()..color = const Color(0xFFF7FBFC));
    canvas.drawRRect(paper, Paint()..color = const Color(0xFFA6BDC2)..style = PaintingStyle.stroke..strokeWidth = 1.5);
    for (final entry in [(24.0, 48.0), (34.0, 31.0)]) {
      canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(23, entry.$1, entry.$2, 5), const Radius.circular(2)), Paint()..color = const Color(0xFF97B2B8));
    }
    for (final bar in [(24.0, 76.0, 20.0, 0xFF91C4E1), (41.0, 62.0, 34.0, 0xFF3286AD), (58.0, 51.0, 45.0, 0xFF01386C)]) {
      canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(bar.$1, bar.$2, 11, bar.$3), const Radius.circular(2)), Paint()..color = Color(bar.$4));
    }
    canvas.drawLine(const Offset(21, 99), const Offset(75, 99), Paint()..color = const Color(0xFFB2C4C9)..strokeWidth = 1.5);
    const center = Offset(89, 89);
    canvas.drawCircle(center, 21, Paint()..color = const Color(0xFF22414B));
    canvas.drawCircle(center, 21, Paint()..color = Colors.white..style = PaintingStyle.stroke..strokeWidth = 2);
    canvas.drawArc(Rect.fromCircle(center: center, radius: 14), -1.57, 4.71, true, Paint()..color = const Color(0xFFB7AA8E));
    canvas.drawArc(Rect.fromCircle(center: const Offset(86, 86), radius: 14), 3.14, 1.57, true, Paint()..color = const Color(0xFFC9D9DD));
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _ReportArtPainter oldDelegate) => false;
}

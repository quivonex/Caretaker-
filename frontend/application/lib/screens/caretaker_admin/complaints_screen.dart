import 'package:flutter/material.dart';

import '../../api/api_exception.dart';
import '../../models/complaints/complaint_model.dart';
import '../../utils/app_colors.dart';
import '../../utils/constants.dart';
import '../../utils/helpers.dart';
import '../../widgets/common/filter_pill.dart';
import '../../widgets/loaders/state_views.dart';
import '../../widgets/tables/resource_config.dart';
import '../../widgets/tables/resource_detail.dart';
import '../shared/complaint_resources.dart';
import '../shared/context_ext.dart';

class AdminComplaintsScreen extends StatefulWidget {
  const AdminComplaintsScreen({super.key});

  @override
  State<AdminComplaintsScreen> createState() => _AdminComplaintsScreenState();
}

class _AdminComplaintsScreenState extends State<AdminComplaintsScreen> {
  static const _navy = Color(0xFF0B4F4B);
  static const _blue = Color(0xFF2BB3AC);
  static const _gold = Color(0xFFB7AA8E);
  late final ResourceConfig<ComplaintModel> _config;
  late Loader<ComplaintModel> _loader;
  final _search = TextEditingController();
  List<ComplaintModel>? _items;
  String? _error;
  String? _filter;
  String? _value;
  int? _total;
  int _request = 0;
  bool _initialized = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialized) return;
    _initialized = true;
    _config = complaintConfig(context);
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
    } catch (e) {
      if (!mounted || request != _request) return;
      setState(() => _error = e is ApiException ? e.message : 'Something went wrong.');
    }
  }

  List<ComplaintModel> get _filtered {
    final query = _search.text.trim().toLowerCase();
    return (_items ?? <ComplaintModel>[]).where((c) {
      return <String>['${c.id}', _config.titleOf(c), _config.subtitleOf?.call(c) ?? '',
        Fmt.label(c.status), for (final f in _config.fields) f.value(c) ?? '']
          .join(' ').toLowerCase().contains(query);
    }).toList();
  }

  void _clear() {
    _filter = null; _value = null; _loader = _config.load;
    _reload();
  }

  Future<void> _pick(String filter) async {
    final values = filter == 'Status' ? Choices.complaintStatus : Choices.priority;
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
                Icon(filter == 'Status' ? Icons.fact_check_outlined : Icons.flag_outlined, color: Colors.white),
                const SizedBox(width: 12),
                Expanded(child: Text('Select $filter', style: const TextStyle(color: Colors.white, fontSize: 19, fontWeight: FontWeight.w700))),
                IconButton(onPressed: () => Navigator.pop(dialog), icon: const Icon(Icons.close, color: Colors.white)),
              ]),
            ),
            Flexible(child: SingleChildScrollView(padding: const EdgeInsets.all(14), child: Column(children: [
              for (final v in values)
                Padding(padding: const EdgeInsets.only(bottom: 8), child: Material(
                  color: _filter == filter && _value == v ? const Color(0xFFDDF3F1) : const Color(0xFFF0FAF8),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: const BorderSide(color: Color(0xFFC4E8E5))),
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
    final api = context.services.complaints;
    _filter = filter;
    _value = selected;
    _loader = filter == 'Status' ? () => api.byStatus(selected) : () => api.byPriority(selected);
    _reload();
  }

  Future<void> _open(ComplaintModel item) async {
    final changedBefore = await _config.onOpen?.call(item) ?? false;
    if (!mounted) return;
    final changed = await Navigator.push<bool>(context, MaterialPageRoute<bool>(builder: (_) => ResourceDetailScreen<ComplaintModel>(config: _config, item: item)));
    if (mounted && (changed == true || changedBefore)) _reload();
  }

  Widget _banner() => Container(
    decoration: BoxDecoration(borderRadius: BorderRadius.circular(20), border: Border.all(color: _blue, width: 1.5), boxShadow: const [BoxShadow(color: Color(0x330B4F4B), blurRadius: 18, offset: Offset(0, 8)), BoxShadow(color: Color(0x1800807A), blurRadius: 5, offset: Offset(0, 2))]),
    child: ClipRRect(borderRadius: BorderRadius.circular(18), child: Stack(children: [
      Positioned.fill(child: CustomPaint(painter: _ComplaintBannerPainter())),
      Padding(padding: const EdgeInsets.fromLTRB(14, 12, 10, 12), child: Row(children: [
        Expanded(flex: 6, child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Container(padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4), decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20), border: Border.all(color: const Color(0xFFB9C9CC))), child: const Text('CARE SUPPORT', style: TextStyle(color: _navy, fontSize: 10, fontWeight: FontWeight.w800))),
          const SizedBox(height: 6),
          const FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: Text('Complaints', style: TextStyle(color: _navy, fontSize: 26, fontWeight: FontWeight.w800))),
          const SizedBox(height: 4),
          Container(width: 36, height: 3, decoration: BoxDecoration(color: _gold, borderRadius: BorderRadius.circular(4))),
          const SizedBox(height: 5),
          const Text('Manage concerns and\nimprove service quality.', style: TextStyle(color: Color(0xFF556569), fontSize: 12, height: 1.3)),
          const SizedBox(height: 8),
          Container(padding: const EdgeInsets.all(5), decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(10), boxShadow: const [BoxShadow(color: Color(0x220B4F4B), blurRadius: 6, offset: Offset(0, 3))]), child: FittedBox(fit: BoxFit.scaleDown, child: Row(mainAxisSize: MainAxisSize.min, children: [
            const Icon(Icons.assignment_outlined, size: 17, color: _navy), const SizedBox(width: 5),
            const Text('Total Complaints', style: TextStyle(color: _navy, fontSize: 11, fontWeight: FontWeight.w700)), const SizedBox(width: 7),
            Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3), decoration: BoxDecoration(borderRadius: BorderRadius.circular(6), gradient: const LinearGradient(colors: [Color(0xFFE3DBC2), _gold])), child: Text(_total?.toString() ?? '—', style: const TextStyle(color: _navy, fontSize: 16, fontWeight: FontWeight.w800))),
          ]))),
        ])),
        const Expanded(flex: 4, child: SizedBox(height: 125, child: CustomPaint(painter: _ComplaintArtPainter()))),
      ])),
      Positioned.fill(child: IgnorePointer(child: Container(margin: const EdgeInsets.all(2), decoration: BoxDecoration(borderRadius: BorderRadius.circular(16), border: Border.all(color: Colors.white, width: 1.5))))),
    ])),
  );

  Widget _searchBar() => SearchFilterBar(
    controller: _search, hintText: 'Search complaints...',
    onChanged: (_) => setState(() {}), onRefresh: _reload,
    options: [
    SearchFilterOption(label: 'All', activeLabel: 'All', selected: _filter == null, onTap: _clear),
    SearchFilterOption(label: 'Status', activeLabel: _filter == 'Status' ? Fmt.label(_value) : 'Status', selected: _filter == 'Status', onTap: () => _pick('Status')),
    SearchFilterOption(label: 'Priority', activeLabel: _filter == 'Priority' ? Fmt.label(_value) : 'Priority', selected: _filter == 'Priority', onTap: () => _pick('Priority')),
    ],
  );

  Color _priorityColor(String? value) {
    switch (value) {
      case 'HIGH': case 'URGENT': case 'CRITICAL': return const Color(0xFF875057);
      case 'MEDIUM': return const Color(0xFF725F40);
      default: return const Color(0xFF264F53);
    }
  }

  Widget _badge(String label, Color color) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
    decoration: BoxDecoration(color: color.withValues(alpha: .10), borderRadius: BorderRadius.circular(20)),
    child: Text(label, style: TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.w700)),
  );

  Widget _card(ComplaintModel item) => Container(
    margin: const EdgeInsets.only(bottom: 12),
    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(17), border: Border.all(color: const Color(0xFFC4E8E5)), boxShadow: const [BoxShadow(color: Color(0x180B4F4B), blurRadius: 10, offset: Offset(0, 5))]),
    child: ClipRRect(borderRadius: BorderRadius.circular(16), child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Container(height: 4, color: _priorityColor(item.priority)),
      Padding(padding: const EdgeInsets.all(13), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Container(padding: const EdgeInsets.all(11), decoration: BoxDecoration(color: const Color(0xFFE7EFF1), borderRadius: BorderRadius.circular(12)), child: const Icon(Icons.report_problem_outlined, color: _navy)),
          const SizedBox(width: 10),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(item.subject, style: const TextStyle(color: _navy, fontSize: 17, fontWeight: FontWeight.w800))])),
          _badge(Fmt.label(item.status), const Color(0xFF32545A)),
        ]),
        const Divider(height: 22),
        _info(Icons.tag, item.complaintNumber),
        const SizedBox(height: 7),
        _info(Icons.person_outline, item.customerEmail),
        const Divider(height: 22),
        Wrap(alignment: WrapAlignment.spaceBetween, crossAxisAlignment: WrapCrossAlignment.center, spacing: 8, runSpacing: 8, children: [
          _badge('${Fmt.label(item.priority)} Priority', _priorityColor(item.priority)),
          Container(padding: const EdgeInsets.all(2), decoration: BoxDecoration(gradient: const LinearGradient(colors: [Color(0xFF3C717D), _navy]), borderRadius: BorderRadius.circular(12), border: Border.all(color: _blue), boxShadow: const [BoxShadow(color: Color(0x330B4F4B), blurRadius: 6, offset: Offset(0, 3))]), child: Material(color: Colors.transparent, child: InkWell(borderRadius: BorderRadius.circular(9), onTap: () => _open(item), child: Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8), decoration: BoxDecoration(borderRadius: BorderRadius.circular(9), border: Border.all(color: Colors.white)), child: const Row(mainAxisSize: MainAxisSize.min, children: [Text('View details', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700)), SizedBox(width: 4), Icon(Icons.chevron_right, color: Colors.white, size: 18)]))))),
        ]),
      ])),
    ])),
  );

  Widget _info(IconData icon, String value) => Row(children: [Icon(icon, size: 16, color: _blue), const SizedBox(width: 7), Expanded(child: Text(value, style: const TextStyle(color: Color(0xFF556569), fontSize: 12)))]);

  @override
  Widget build(BuildContext context) {
    final items = _filtered;
    return RefreshIndicator(onRefresh: _reload, child: ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        _banner(), const SizedBox(height: 16),
        _searchBar(), const SizedBox(height: 15),
        Container(padding: const EdgeInsets.all(12), decoration: BoxDecoration(color: const Color(0xFFEBF1F2), borderRadius: BorderRadius.circular(12), border: Border.all(color: _blue)), child: Row(children: [const Icon(Icons.assignment_outlined, color: _navy), const SizedBox(width: 8), const Expanded(child: Text('Complaint Records', style: TextStyle(color: _navy, fontWeight: FontWeight.w700))), if (_items != null) Text('${items.length} ${items.length == 1 ? 'record' : 'records'}', style: const TextStyle(color: _navy, fontSize: 12))])),
        const SizedBox(height: 12),
        if (_error != null) StateCard(icon: Icons.wifi_off_rounded, title: 'Complaints could not load', message: _error, onAction: _reload, isError: true)
        else if (_items == null) const Padding(padding: EdgeInsets.symmetric(vertical: 40), child: LoadingView())
        else if (items.isEmpty) StateCard(icon: Icons.assignment_outlined, title: _search.text.trim().isEmpty ? 'No complaints.' : 'No matching complaints.')
          else ...items.map(_card),
      ],
    ));
  }
}

class _ComplaintBannerPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(rect, Paint()..shader = const LinearGradient(colors: [Colors.white, Color(0xFFC4E8E5)]).createShader(rect));
    final w = size.width, h = size.height;
    final edge = Path()..moveTo(w * .69, 0)..quadraticBezierTo(w * .54, h * .55, w * .60, h);
    final right = Path.from(edge)..lineTo(w, h)..lineTo(w, 0)..close();
    canvas.drawPath(right, Paint()..shader = const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFF467580), Color(0xFF192E35)]).createShader(rect));
    canvas.drawPath(edge, Paint()..color = const Color(0xFFB7AA8E)..style = PaintingStyle.stroke..strokeWidth = 4);
    final wave = Path()..moveTo(w * .49, h)..quadraticBezierTo(w * .77, h * .72, w, h * .84)..lineTo(w, h)..close();
    canvas.drawPath(wave, Paint()..color = const Color(0xFF527F89));
  }
  @override
  bool shouldRepaint(covariant _ComplaintBannerPainter oldDelegate) => false;
}

class _ComplaintArtPainter extends CustomPainter {
  const _ComplaintArtPainter();
  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    final scale = (size.width / 110 < size.height / 125 ? size.width / 110 : size.height / 125);
    canvas.translate((size.width - 110 * scale) / 2, (size.height - 125 * scale) / 2);
    canvas.scale(scale);
    final paper = RRect.fromRectAndRadius(const Rect.fromLTWH(20, 12, 70, 94), const Radius.circular(9));
    canvas.drawRRect(paper.shift(const Offset(5, 6)), Paint()..color = const Color(0x6614262C));
    canvas.drawRRect(paper, Paint()..shader = const LinearGradient(colors: [Colors.white, Color(0xFFD3E1E4)]).createShader(paper.outerRect));
    canvas.drawRRect(paper, Paint()..color = const Color(0xFF9CB7BE)..style = PaintingStyle.stroke..strokeWidth = 2);
    canvas.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(37, 5, 36, 16), const Radius.circular(5)), Paint()..color = const Color(0xFFB7AA8E));
    for (final y in [33.0, 49.0, 65.0, 81.0]) {
      canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(29, y, 9, 9), const Radius.circular(2)), Paint()..color = const Color(0xFF00807A));
      canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(45, y + 2, 34, 5), const Radius.circular(2)), Paint()..color = const Color(0xFFA6BBC0));
    }
    canvas.drawCircle(const Offset(88, 103), 21, Paint()..color = const Color(0xFF00807A));
    canvas.drawCircle(const Offset(88, 103), 21, Paint()..color = Colors.white..style = PaintingStyle.stroke..strokeWidth = 2);
    final triangle = Path()..moveTo(88, 89)..lineTo(101, 113)..lineTo(75, 113)..close();
    canvas.drawPath(triangle, Paint()..color = const Color(0xFFD3C7AB));
    canvas.drawLine(const Offset(88, 96), const Offset(88, 104), Paint()..color = const Color(0xFF0B4F4B)..strokeWidth = 3..strokeCap = StrokeCap.round);
    canvas.drawCircle(const Offset(88, 109), 1.7, Paint()..color = const Color(0xFF0B4F4B));
    canvas.restore();
  }
  @override
  bool shouldRepaint(covariant _ComplaintArtPainter oldDelegate) => false;
}

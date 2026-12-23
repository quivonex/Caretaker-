import 'package:flutter/material.dart' hide Text;

import '../../l10n/tr_text.dart';
import '../../api/api_exception.dart';
import '../../models/reports/report_model.dart';
import '../../utils/app_colors.dart';
import '../../utils/constants.dart';
import '../../utils/helpers.dart';
import '../../widgets/common/filter_pill.dart';
import '../../widgets/loaders/state_views.dart';
import '../../widgets/simple/motion.dart';
import '../../widgets/simple/simple_design.dart' show IconTile, SimpleCard;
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
  static const _navy = Color(0xFF0A4F49);
  static const _blue = Color(0xFF2BAE9F);
  late final ResourceConfig<ReportModel> _config;
  late Loader<ReportModel> _loader;
  final _search = TextEditingController();
  List<ReportModel>? _items;
  String? _error;
  String? _filter;
  String? _value;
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
      setState(() => _items = items);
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
              decoration: const BoxDecoration(gradient: LinearGradient(colors: [Color(0xFF388178), _navy])),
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
                  color: _filter == filter && _value == v ? const Color(0xFFDCEFEC) : const Color(0xFFEDF6F5),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: const BorderSide(color: Color(0xFFBFE2DD))),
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

  Widget _card(ReportModel item) {
    final t = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: SimpleCard(
        onTap: () => _open(item),
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(children: [
              IconTile(Icons.pie_chart_outline_rounded,
                  size: 40, color: Accents.forText(item.reportType)),
              const SizedBox(width: 10),
              Expanded(child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(item.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: t.titleSmall),
                  Text(Fmt.label(item.reportType), style: t.bodySmall),
                ],
              )),
              const Icon(Icons.chevron_right_rounded, color: AppColors.textSubtle),
            ]),
            const SizedBox(height: 8),
            Wrap(spacing: 14, runSpacing: 4, children: [
              _meta(Icons.event_rounded, Accents.green,
                  'From ${Fmt.date(item.dateFrom) ?? '—'}'),
              if (item.dateTo != null)
                _meta(Icons.event_available_rounded, Accents.orange,
                    'To ${Fmt.date(item.dateTo) ?? '—'}'),
              _meta(Icons.access_time_rounded, Accents.blue,
                  Fmt.dateTime(item.createdAt) ?? '—'),
            ]),
          ],
        ),
      ),
    );
  }

  Widget _meta(IconData icon, Color color, String text) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: color),
          const SizedBox(width: 4),
          Text(text, style: Theme.of(context).textTheme.bodySmall),
        ],
      );

  Future<void> _generate() async {
    final changed = await showGenerateReportDialog(context);
    if (mounted && changed) await _reload();
  }

  @override
  Widget build(BuildContext context) {
    final items = _filtered;
    return Stack(children: [Positioned.fill(child: RefreshIndicator(onRefresh: _reload, child: ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 88),
      children: [
        _searchBar(), const SizedBox(height: 12),
        if (_error != null) StateCard(icon: Icons.wifi_off_rounded, title: 'Reports could not load', message: _error, onAction: _reload, isError: true)
        else if (_items == null) const Padding(padding: EdgeInsets.symmetric(vertical: 40), child: LoadingView())
        else if (items.isEmpty) StateCard(icon: Icons.bar_chart_rounded, title: _search.text.trim().isEmpty ? 'No reports generated.' : 'No matching reports.')
          else ...items.map(_card),
      ],
    ))), Positioned(right: 16, bottom: 16, child: FloatingActionButton.extended(heroTag: null, onPressed: _generate, icon: const Icon(Icons.add_chart), label: const Text('Generate report'))),]);
  }
}


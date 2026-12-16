import 'package:flutter/material.dart';

import '../../api/api_exception.dart';
import '../../models/base_model.dart';
import '../../models/notifications/notification_model.dart';
import '../../models/performance/performance_model.dart';
import '../../utils/app_colors.dart';
import '../../utils/constants.dart';
import '../../utils/helpers.dart';
import '../../utils/json.dart';
import '../../widgets/app_bars/section_header.dart';
import '../../widgets/cards/record_card.dart';
import '../../widgets/common/filter_pill.dart';
import '../../widgets/common/status_chip.dart';
import '../../widgets/loaders/state_views.dart';
import '../../widgets/tables/inbox_widgets.dart';
import '../../widgets/tables/resource_config.dart';
import '../../widgets/tables/resource_detail.dart';
import '../../widgets/text_fields/form_field_spec.dart';
import '../shared/context_ext.dart';
import '../shared/performance_resources.dart';

// Admin Performance owns its layout; it does not depend on the common ResourcePage.
class AdminPerformanceScreen extends StatelessWidget {
  const AdminPerformanceScreen({super.key});

  @override
  Widget build(BuildContext context) => _PerformanceResourcePage<PerformanceModel>(
    config: performanceConfig(context),
    performanceDesign: true,
  );
}

class _PerformanceResourcePage<T extends BaseModel> extends StatefulWidget {
  const _PerformanceResourcePage({required this.config, this.performanceDesign = false});

  final ResourceConfig<T> config;
  final bool performanceDesign;

  @override
  State<_PerformanceResourcePage<T>> createState() => _ResourcePageState<T>();
}

class _ResourcePageState<T extends BaseModel> extends State<_PerformanceResourcePage<T>> {
  static const int _pageSize = 100;

  late final ResourceConfig<T> _config = widget.config;
  late Loader<T> _loader = _config.load;
  String? _filter;
  String? _selectedLabel;
  String? _selectedStatus;
  DateTimeRange? _selectedPeriod;
  Option? _selectedCaretaker;
  int? _totalReports;
  List<T>? _items;
  String? _error;
  final TextEditingController _search = TextEditingController();
  String _type = 'ALL';
  bool _unreadOnly = false;
  int? _unread;
  int _visible = _pageSize;
  int _request = 0;

  @override
  void initState() {
    super.initState();
    _reload();
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  /// The backend filters by one thing at a time: unread or type.
  void _filterInbox(Inbox<T> inbox, {String? type, bool? unreadOnly}) {
    if (unreadOnly != null) {
      _unreadOnly = unreadOnly;
      if (unreadOnly) _type = 'ALL';
    }
    if (type != null) {
      _type = type;
      if (type != 'ALL') _unreadOnly = false;
    }
    _loader = _unreadOnly
        ? inbox.unread
        : (_type == 'ALL' ? _config.load : inbox.byType(_type));
    _visible = _pageSize;
    _reload();
  }

  Future<void> _loadUnread(int request, Future<List<T>> pending) async {
    try {
      final unread = await pending;
      if (!mounted || request != _request) return;
      setState(() => _unread = unread.length);
      InboxUnreadChanged(unread.length).dispatch(context);
    } catch (_) {
      // The count stays unknown; the list shows its own errors.
    }
  }

  Future<void> _reload() async {
    final request = ++_request;
    setState(() {
      _items = null;
      _error = null;
      _unread = null;
    });
    final inbox = _config.inbox;
    final pending = Future<List<T>>.sync(_loader);
    if (inbox != null) {
      _loadUnread(
        request,
        _unreadOnly ? pending : Future<List<T>>.sync(inbox.unread),
      );
    }
    try {
      final items = await pending;
      if (!mounted || request != _request) return;
      setState(() {
        _items = items;
        if (_filter == null) _totalReports = items.length;
      });
    } catch (error) {
      if (!mounted || request != _request) return;
      setState(() => _error =
      error is ApiException ? error.message : 'Something went wrong.');
    }
  }

  List<T> get _filtered {
    final items = _items ?? <T>[];
    final query = _search.text.trim().toLowerCase();
    if (query.isEmpty) return items;
    return items.where((item) {
      final text = <String>[
        '${item.id}',
        _config.titleOf(item),
        _config.subtitleOf?.call(item) ?? '',
        Fmt.label(_config.statusOf?.call(item)),
        for (final field in _config.fields) field.value(item) ?? '',
      ].join(' ').toLowerCase();
      return text.contains(query);
    }).toList();
  }

  Future<void> _open(T item) async {
    var changed = false;
    try {
      changed = await _config.onOpen?.call(item) ?? false;
    } catch (_) {
      // Opening the record is still possible.
    }
    if (!mounted) return;
    final acted = await Navigator.push<bool>(
      context,
      MaterialPageRoute<bool>(
        builder: (_) => ResourceDetailScreen<T>(config: _config, item: item),
      ),
    );
    if (mounted && (changed || acted == true)) _reload();
  }

  Future<void> _applyFilter(ListFilter<T> filter) async {
    if (widget.performanceDesign && T == PerformanceModel) {
      await _pickPerformanceFilter(filter);
      return;
    }
    final loader = await filter.pick(context);
    if (loader == null || !mounted) return;
    _loader = loader;
    _filter = filter.label;
    _visible = _pageSize;
    _reload();
  }

  void _clearFilter() {
    _loader = _config.load;
    _filter = null;
    _selectedLabel = null;
    _selectedStatus = null;
    _selectedPeriod = null;
    _selectedCaretaker = null;
    _visible = _pageSize;
    _reload();
  }

  Future<void> _runListAction(ListAction action) async {
    final changed = await action.run(context);
    if (changed && mounted) _reload();
  }

  /// Intro text, filters, search field and section title above the records.
  Widget _header(int? count) {
    final textTheme = Theme.of(context).textTheme;
    final inbox = _config.inbox;
    if (inbox != null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            _config.notice ?? 'Updates and announcements sent to you.',
            style: textTheme.bodyLarge?.copyWith(color: AppColors.textMuted),
          ),
          const SizedBox(height: 14),
          InboxHero(
            unreadCount: _unread,
            types: inbox.types,
            type: _type,
            unreadOnly: _unreadOnly,
            onType: (value) => _filterInbox(inbox, type: value),
            onUnreadOnly: (value) => _filterInbox(inbox, unreadOnly: value),
            onRefresh: _reload,
            onMarkAllRead: (_unread ?? 0) == 0
                ? null
                : () => _runListAction(
                ListAction('', Icons.done_all, inbox.markAllRead)),
          ),
          if (_config.listActions.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 12, bottom: 4),
              child: Wrap(
                spacing: 9,
                runSpacing: 8,
                children: [
                  for (final action in _config.listActions)
                    if (action.label == 'Delete all')
                      OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size(0, 46),
                          backgroundColor: const Color(0xFFFCF8F9),
                          foregroundColor: const Color(0xFF844955),
                          side: const BorderSide(color: Color(0xFFD1B7BD)),
                          shape: const StadiumBorder(),
                        ),
                        onPressed: () => _runListAction(action),
                        icon: Icon(action.icon, size: 18),
                        label: Text(action.label),
                      )
                    else
                      DecoratedBox(
                        decoration: const BoxDecoration(
                          gradient: LinearGradient(
                            colors: [Color(0xFF1D3740), Color(0xFF2D5964)],
                          ),
                          borderRadius: BorderRadius.all(Radius.circular(32)),
                          boxShadow: [
                            BoxShadow(
                              color: Color(0x40274C57),
                              blurRadius: 9,
                              offset: Offset(0, 4),
                            ),
                          ],
                        ),
                        child: FilledButton.icon(
                          style: FilledButton.styleFrom(
                            minimumSize: const Size(0, 46),
                            backgroundColor: Colors.transparent,
                            foregroundColor: Colors.white,
                            shape: const StadiumBorder(),
                          ),
                          onPressed: () => _runListAction(action),
                          icon: Icon(action.icon, size: 18),
                          label: Text(action.label),
                        ),
                      ),
                ],
              ),
            ),
          SectionHeader(
            _config.title,
            icon: _config.icon,
            trailing: count == null ? null : TonalPill(count == 1 ? '1 record' : '$count records'),
          ),
        ],
      );
    }
    final secondary = _config.listActions.skip(1).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (widget.performanceDesign)
          _performanceHero(_totalReports)
        else
          Text(
            _config.notice ??
                'View and manage your ${_config.title.toLowerCase()}.',
            style: textTheme.bodyLarge?.copyWith(color: AppColors.textMuted),
          ),
        const SizedBox(height: 14),
        SearchFilterBar(
          controller: _search, hintText: 'Search performance...',
          onChanged: (_) => setState(() => _visible = _pageSize), onRefresh: _reload,
          options: [
          if (_config.filters.isNotEmpty) SearchFilterOption(label: 'All', selected: _filter == null, onTap: _clearFilter),
          for (final filter in _config.filters)
            SearchFilterOption(label: filter.label, activeLabel: _filter == filter.label ? (_selectedLabel ?? filter.label) : filter.label, selected: _filter == filter.label, onTap: () => _applyFilter(filter), icon: _performanceIcon(filter.label)),
          ],
        ),
        if (secondary.isNotEmpty)
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.only(top: 10),
            child: Row(
              children: [
                for (final action in secondary)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ActionChip(
                      avatar: Icon(action.icon, size: 18),
                      label: Text(action.label),
                      shape: const StadiumBorder(),
                      onPressed: () => _runListAction(action),
                    ),
                  ),
              ],
            ),
          ),
        const SizedBox(height: 6),
        if (widget.performanceDesign) _performanceHeading(count) else SectionHeader(
          _config.title,
          icon: _config.icon,
          trailing: count == null ? null : TonalPill(count == 1 ? '1 record' : '$count records'),
        ),
      ],
    );
  }

  static const _navy = Color(0xFF0B4F4B);
  static const _blue = Color(0xFF2BB3AC);
  IconData? _performanceIcon(String label) {
    switch (label) {
      case 'Status': return Icons.keyboard_arrow_down_rounded;
      case 'Period': return Icons.calendar_today_outlined;
      case 'Caretaker': return Icons.person_outline;
      default: return null;
    }
  }

  Widget _performanceHero(int? count) => Container(
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: _blue, width: 1.5),
      boxShadow: const [
        BoxShadow(color: Color(0x550B4F4B), blurRadius: 20, offset: Offset(0, 9)),
        BoxShadow(color: Color(0x1800807A), blurRadius: 5, offset: Offset(0, 2)),
      ],
    ),
    child: ClipRRect(
      borderRadius: BorderRadius.circular(18),
      child: AspectRatio(
        aspectRatio: 2.7,
        child: LayoutBuilder(builder: (context, c) => Stack(fit: StackFit.expand, children: [
          Image.asset('assets/images/performance_banner.png', fit: BoxFit.fill),
          Positioned(left: c.maxWidth * .333, top: c.maxHeight * .70,
              width: c.maxWidth * .098, height: c.maxHeight * .18,
              child: Container(
                alignment: Alignment.center,
                decoration: BoxDecoration(borderRadius: BorderRadius.circular(9), gradient: const LinearGradient(colors: [Color(0xFFE3DBC2), Color(0xFFA8956C)])),
                child: FittedBox(fit: BoxFit.scaleDown, child: Text(count?.toString() ?? '—', style: const TextStyle(color: _navy, fontWeight: FontWeight.w800, fontSize: 18))),
              )),
          Positioned.fill(child: IgnorePointer(child: Container(decoration: BoxDecoration(borderRadius: BorderRadius.circular(18), border: Border.all(color: Colors.white, width: 2))))),
        ])),
      ),
    ),
  );

  Widget _performanceButton(String label, IconData icon, VoidCallback onTap) => Container(
    decoration: BoxDecoration(
      gradient: const LinearGradient(colors: [Color(0xFF346A75), _navy]),
      borderRadius: BorderRadius.circular(12), border: Border.all(color: _blue, width: 2),
      boxShadow: const [BoxShadow(color: Color(0x400B4F4B), blurRadius: 8, offset: Offset(0, 4))],
    ),
    padding: const EdgeInsets.all(2),
    child: Material(color: Colors.transparent, child: InkWell(onTap: onTap, borderRadius: BorderRadius.circular(9), child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
      decoration: BoxDecoration(borderRadius: BorderRadius.circular(9), border: Border.all(color: Colors.white)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [Icon(icon, color: Colors.white, size: 19), const SizedBox(width: 7), Text(label, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700))]),
    ))),
  );

  Widget _performanceFilters() {
    final labels = <String>['All', ..._config.filters.map((f) => f.label)];
    return LayoutBuilder(builder: (context, constraints) {
      final gap = constraints.maxWidth < 360 ? 5.0 : 8.0;
      final minWidth = labels.length * 65.0 + (labels.length - 1) * gap;
      final width = constraints.maxWidth < minWidth ? minWidth : constraints.maxWidth;
      return SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        clipBehavior: Clip.none,
        padding: const EdgeInsets.symmetric(vertical: 5),
        child: SizedBox(
          width: width,
          child: Row(children: [
            for (var i = 0; i < labels.length; i++) ...[
              if (i > 0) SizedBox(width: gap),
              Expanded(
                flex: labels[i] == 'All' ? 7 : labels[i] == 'Caretaker' ? 12 : 10,
                child: SizedBox(
                  height: 40,
                  child: Tooltip(
                    message: _filter == labels[i] ? (_selectedLabel ?? labels[i]) : labels[i],
                    child: FilterPill(
                      label: _filter == labels[i] ? (_selectedLabel ?? labels[i]) : labels[i],
                      icon: (i == 0 && _filter == null) || _filter == labels[i]
                          ? Icons.check_rounded : i == 0 ? Icons.grid_view_rounded : _performanceIcon(labels[i]),
                      selected: i == 0 ? _filter == null : _filter == labels[i],
                      margin: EdgeInsets.zero,
                      onTap: i == 0 ? _clearFilter : () => _applyFilter(_config.filters[i - 1]),
                    ),
                  ),
                ),
              ),
            ],
          ]),
        ),
      );
    });
  }

  Future<void> _pickPerformanceFilter(ListFilter<T> filter) async {
    final api = context.services.performance;
    Loader<T>? loader;
    String? label;
    switch (filter.label) {
      case 'Status':
        final value = await showDialog<String>(
          context: context,
          builder: (dialog) => _filterDialog(
            dialog, 'Performance status', 'Select a report rating', Icons.insights_rounded,
            Column(mainAxisSize: MainAxisSize.min, children: [
              for (final status in Choices.performanceStatus)
                _filterOption(Fmt.label(status), _selectedStatus == status && _filter == 'Status',
                        () => Navigator.pop(dialog, status)),
            ]),
          ),
        );
        if (!mounted || value == null) return;
        _selectedStatus = value;
        label = Fmt.label(value);
        loader = () async => (await api.byStatus(value)).cast<T>();
        break;
      case 'Period':
        final range = await showDialog<DateTimeRange>(
          context: context,
          builder: (_) => _PerformancePeriodDialog(initial: _selectedPeriod),
        );
        if (!mounted || range == null) return;
        _selectedPeriod = range;
        final start = Fmt.apiDate(range.start);
        final end = Fmt.apiDate(range.end);
        label = '${range.start.day}/${range.start.month} – ${range.end.day}/${range.end.month}';
        loader = () async => (await api.byDate(start, end)).cast<T>();
        break;
      case 'Caretaker':
        final lookup = context.lookup;
        final value = await showDialog<Option>(
          context: context,
          builder: (dialog) => _filterDialog(dialog, 'Select caretaker', 'Choose a care team member', Icons.person_search_rounded,
            _PerformanceCaretakerPicker(load: () => lookup.caretakerUsers(<String, dynamic>{}), selected: _selectedCaretaker?.value),
          ),
        );
        if (!mounted || value == null) return;
        _selectedCaretaker = value;
        label = value.label;
        loader = () async => (await api.byCaretaker(asInt(value.value))).cast<T>();
        break;
      default:
        loader = await filter.pick(context);
        label = filter.label;
    }
    if (!mounted || loader == null) return;
    setState(() {
      _loader = loader!;
      _filter = filter.label;
      _selectedLabel = label;
      _visible = _pageSize;
    });
    await _reload();
  }

  Widget _filterDialog(BuildContext dialog, String title, String subtitle, IconData icon, Widget body) => Dialog(
    insetPadding: const EdgeInsets.symmetric(horizontal: 22, vertical: 24),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(23)),
    clipBehavior: Clip.antiAlias,
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 420),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Container(
          padding: const EdgeInsets.all(18),
          decoration: const BoxDecoration(gradient: LinearGradient(colors: [Color(0xFF009C95), _navy])),
          child: Row(children: [
            Container(padding: const EdgeInsets.all(10), decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(12)), child: Icon(icon, color: Colors.white)),
            const SizedBox(width: 12),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title, style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w800)),
              Text(subtitle, style: const TextStyle(color: Color(0xFFE8F0F2), fontSize: 12)),
            ])),
            IconButton(onPressed: () => Navigator.pop(dialog), icon: const Icon(Icons.close_rounded, color: Colors.white)),
          ]),
        ),
        Flexible(child: SingleChildScrollView(padding: const EdgeInsets.all(14), child: body)),
      ]),
    ),
  );

  Widget _filterOption(String label, bool selected, VoidCallback onTap) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Material(
      color: selected ? const Color(0xFFDDF3F1) : const Color(0xFFF0FAF8),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13), side: BorderSide(color: selected ? _blue : const Color(0xFFDCE4E7))),
      child: ListTile(
        onTap: onTap,
        leading: Icon(selected ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded, color: _blue),
        title: Text(label, style: const TextStyle(color: _navy, fontWeight: FontWeight.w700)),
        trailing: const Icon(Icons.chevron_right_rounded, color: _navy),
      ),
    ),
  );

  Widget _performanceSearch() {
    final radius = BorderRadius.circular(17);
    return Container(
      padding: const EdgeInsets.only(bottom: 2),
      decoration: BoxDecoration(
        borderRadius: radius,
        gradient: const LinearGradient(
          colors: [Color(0xFF274C56), Color(0xFFA8BBBF)],
        ),
        boxShadow: const [
          BoxShadow(color: Color(0x300B4F4B), blurRadius: 12,
              offset: Offset(0, 5)),
        ],
      ),
      child: Container(
        padding: const EdgeInsets.all(1),
        decoration: BoxDecoration(
          borderRadius: radius,
          border: Border.all(color: const Color(0xFFB9C9CC), width: 1.2),
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Colors.white, Color(0xFFEFF3F4)],
          ),
        ),
        child: Material(
          color: Colors.transparent,
          borderRadius: radius,
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _search,
                  textInputAction: TextInputAction.search,
                  onChanged: (_) => setState(() => _visible = _pageSize),
                  decoration: InputDecoration(
                    hintText: 'Search performance...',
                    hintStyle: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: AppColors.textMuted,
                    ),
                    prefixIcon: const Icon(Icons.search_rounded,
                        color: Color(0xFF576467), size: 23),
                    prefixIconConstraints: const BoxConstraints(minWidth: 46),
                    filled: false,
                    isDense: true,
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    contentPadding: const EdgeInsets.symmetric(vertical: 15),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(5),
                child: Material(
                  color: Colors.transparent,
                  borderRadius: BorderRadius.circular(12),
                  clipBehavior: Clip.antiAlias,
                  child: Ink(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(12),
                      gradient: const LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [Color(0xFF3A6D77), Color(0xFF0B4F4B)],
                      ),
                    ),
                    child: IconButton(
                      tooltip: 'Refresh performance',
                      onPressed: _reload,
                      padding: EdgeInsets.zero,
                      icon: const Icon(Icons.refresh_rounded,
                          color: Colors.white, size: 23),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _performanceHeading(int? count) => Container(
    margin: const EdgeInsets.only(top: 8, bottom: 10), padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(color: const Color(0xFFEFF4F5), borderRadius: BorderRadius.circular(12), border: Border.all(color: _blue)),
    child: Row(children: [const Icon(Icons.insights_outlined, color: _navy), const SizedBox(width: 8), const Expanded(child: Text('Performance Records', style: TextStyle(color: _navy, fontWeight: FontWeight.w700))), if (count != null) TonalPill(count == 1 ? '1 record' : '$count records')]),
  );

  Widget _performanceError(String error) => Container(
    padding: const EdgeInsets.all(20), decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: const Color(0xFFDBE4E6)), boxShadow: const [BoxShadow(color: Color(0x180B4F4B), blurRadius: 10, offset: Offset(0, 4))]),
    child: Column(children: [const Icon(Icons.cloud_off_rounded, size: 44, color: _blue), const SizedBox(height: 12), const Text('Performance could not load', textAlign: TextAlign.center, style: TextStyle(color: _navy, fontWeight: FontWeight.w700, fontSize: 16)), const SizedBox(height: 8), Text(error, textAlign: TextAlign.center), const SizedBox(height: 14), _performanceButton('Try again', Icons.refresh_rounded, _reload)]),
  );

  Widget _card(T item, {String? inboxDate}) {
    final inbox = _config.inbox;
    if (inbox != null) {
      return InboxCard(
        title: _config.titleOf(item),
        type: inbox.typeLabel(item),
        date: inboxDate ?? inbox.dateLabel(item),
        message: _config.subtitleOf?.call(item),
        read: inbox.isRead(item),
        onView: () => _open(item),
        onMarkRead: () async {
          final changed = await inbox.markRead(context, item);
          if (changed && mounted) _reload();
        },
      );
    }
    final preview = <String>[];
    for (final field in _config.fields.where((f) => f.column)) {
      final value = field.value(item);
      if (value != null && value.isNotEmpty && value != '-') {
        preview.add('${field.label}: $value');
      }
      if (preview.length == 2) break;
    }
    return RecordCard(
      title: _config.titleOf(item),
      subtitle: _config.subtitleOf?.call(item),
      status: _config.statusOf?.call(item),
      reference: '',
      pills: preview,
      onTap: () => _open(item),
    );
  }

  @override
  Widget build(BuildContext context) {
    final error = _error;
    final primary = _config.inbox != null || _config.listActions.isEmpty
        ? null
        : _config.listActions.first;
    final all = _items == null ? null : _filtered;
    final inbox = _config.inbox;
    final dates = <int, DateTime?>{
      if (inbox != null && all != null)
        for (final item in all)
          if (item is NotificationModel)
            item.id: DateTime.tryParse(item.createdAt)?.toLocal(),
    };
    final now = DateTime.now();
    final yesterday = DateTime(now.year, now.month, now.day - 1);
    const sections = ['Today', 'Yesterday', 'Earlier'];

    int sectionIndex(T item) {
      final date = dates[item.id];
      if (DateUtils.isSameDay(date, now)) return 0;
      if (DateUtils.isSameDay(date, yesterday)) return 1;
      return 2;
    }

    final ordered = dates.isEmpty || all == null
        ? all
        : (all.toList()..sort((a, b) {
      final sectionOrder = sectionIndex(a).compareTo(sectionIndex(b));
      if (sectionOrder != 0) return sectionOrder;
      final aDate = dates[a.id];
      final bDate = dates[b.id];
      if (aDate == null && bDate == null) return b.id.compareTo(a.id);
      if (aDate == null) return 1;
      if (bDate == null) return -1;
      final dateOrder = bDate.compareTo(aDate);
      return dateOrder == 0 ? b.id.compareTo(a.id) : dateOrder;
    }));
    final shown = ordered?.take(_visible).toList() ?? <T>[];
    final newToday = inbox == null || all == null
        ? 0
        : all.where((item) =>
    sectionIndex(item) == 0 && !inbox.isRead(item)).length;
    final Widget? state;
    if (error != null) {
      state = widget.performanceDesign ? _performanceError(error) : StateCard(
          icon: Icons.wifi_off_rounded,
          title: '${_config.title} could not load',
          message: error,
          onAction: _reload,
          isError: true);
    } else if (all == null) {
      state = const Padding(
          padding: EdgeInsets.symmetric(vertical: 48), child: LoadingView());
    } else if (all.isEmpty) {
      if (inbox != null) {
        final isFiltered = _unreadOnly || _type != 'ALL';
        state = InboxEmptyCard(
          title: isFiltered ? 'No matching notifications.' : _config.emptyMessage,
          subtitle: isFiltered
              ? 'Try changing the filters.'
              : 'When you get updates, they will appear here.',
        );
      } else {
        state = StateCard(
          icon: _config.icon,
          title: _search.text.trim().isEmpty
              ? _config.emptyMessage
              : 'No results for "${_search.text.trim()}".',
        );
      }
    } else {
      state = null;
    }
    final more = all != null && all.length > shown.length;
    return Stack(
      children: [
        Positioned.fill(
          child: RefreshIndicator(
            onRefresh: _reload,
            child: ListView.builder(
              physics: const AlwaysScrollableScrollPhysics(),
              // Room below the last card for the floating button.
              padding: EdgeInsets.fromLTRB(
                  16, 4, 16, primary == null ? 24 : 96),
              // Header, then either one state card or the records.
              itemCount: 1 +
                  (state != null ? 1 : shown.length + (more ? 1 : 0)),
              itemBuilder: (context, index) {
                if (index == 0) return _header(all?.length);
                if (state != null) return state;
                if (index <= shown.length) {
                  final item = shown[index - 1];
                  if (inbox == null) return _card(item);
                  final section = sectionIndex(item);
                  final first = index == 1 ||
                      sectionIndex(shown[index - 2]) != section;
                  final date = dates[item.id];
                  final time = date == null || section == 2
                      ? null
                      : TimeOfDay.fromDateTime(date).format(context);
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (first)
                        InboxDateHeader(
                          sections[section],
                          unread: section == 0 ? newToday : 0,
                        ),
                      Padding(
                        padding: const EdgeInsets.only(bottom: 9),
                        child: _card(item, inboxDate: time),
                      ),
                    ],
                  );
                }
                return FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.tonal,
                    foregroundColor: AppColors.primary,
                  ),
                  onPressed: () => setState(() => _visible += _pageSize),
                  child: const Text('Load more'),
                );
              },
            ),
          ),
        ),
        if (primary != null)
          Positioned(
            right: 16,
            bottom: 16,
            child: widget.performanceDesign ? _performanceButton(primary.label, Icons.add, () => _runListAction(primary)) : FloatingActionButton.extended(
              // Several lists can be alive at once (tabs), so no hero.
              heroTag: null,
              icon: Icon(primary.icon),
              label: Text(primary.label),
              onPressed: () => _runListAction(primary),
            ),
          ),
      ],
    );
  }
}


class _PerformanceCaretakerPicker extends StatefulWidget {
  const _PerformanceCaretakerPicker({required this.load, this.selected});
  final Future<List<Option>> Function() load;
  final Object? selected;
  @override
  State<_PerformanceCaretakerPicker> createState() => _PerformanceCaretakerPickerState();
}

class _PerformanceCaretakerPickerState extends State<_PerformanceCaretakerPicker> {
  late Future<List<Option>> _pending = widget.load();
  String _query = '';
  @override
  Widget build(BuildContext context) => Column(mainAxisSize: MainAxisSize.min, children: [
    TextField(
      onChanged: (value) => setState(() => _query = value.trim().toLowerCase()),
      decoration: InputDecoration(hintText: 'Search caretaker...', prefixIcon: const Icon(Icons.search_rounded), border: OutlineInputBorder(borderRadius: BorderRadius.circular(14))),
    ),
    const SizedBox(height: 12),
    FutureBuilder<List<Option>>(
      future: _pending,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) return const Padding(padding: EdgeInsets.all(24), child: CircularProgressIndicator());
        if (snapshot.hasError) return Column(children: [const Text('Could not load caretakers.'), TextButton.icon(onPressed: () => setState(() => _pending = widget.load()), icon: const Icon(Icons.refresh), label: const Text('Try again'))]);
        final options = (snapshot.data ?? const <Option>[]).where((o) => o.label.toLowerCase().contains(_query)).toList();
        if (options.isEmpty) return const Padding(padding: EdgeInsets.all(16), child: Text('No caretakers found.'));
        return ConstrainedBox(constraints: const BoxConstraints(maxHeight: 310), child: ListView.separated(
          shrinkWrap: true,
          itemCount: options.length,
          separatorBuilder: (_, __) => const SizedBox(height: 7),
          itemBuilder: (context, index) {
            final option = options[index];
            final selected = option.value == widget.selected;
            return Material(color: selected ? const Color(0xFFDDF3F1) : const Color(0xFFF0FAF8), borderRadius: BorderRadius.circular(12), child: ListTile(
              leading: const CircleAvatar(backgroundColor: Color(0xFFC4E8E5), child: Icon(Icons.person_outline_rounded, color: Color(0xFF0B4F4B))),
              title: Text(option.label, style: const TextStyle(color: Color(0xFF0B4F4B), fontWeight: FontWeight.w600)),
              trailing: Icon(selected ? Icons.check_circle_rounded : Icons.chevron_right_rounded, color: const Color(0xFF00807A)),
              onTap: () => Navigator.pop(context, option),
            ));
          },
        ));
      },
    ),
  ]);
}


/// Compact month-by-month date range picker, scoped to Admin Performance.
class _PerformancePeriodDialog extends StatefulWidget {
  const _PerformancePeriodDialog({this.initial});
  final DateTimeRange? initial;
  @override
  State<_PerformancePeriodDialog> createState() => _PerformancePeriodDialogState();
}

class _PerformancePeriodDialogState extends State<_PerformancePeriodDialog> {
  static const navy = Color(0xFF0B4F4B);
  static const blue = Color(0xFF00807A);
  late DateTime _month;
  DateTime? _start;
  DateTime? _end;
  @override
  void initState() {
    super.initState();
    _start = widget.initial?.start;
    _end = widget.initial?.end;
    final date = _start ?? DateTime.now();
    _month = DateTime(date.year, date.month);
  }
  void _select(DateTime date) {
    setState(() {
      if (_start == null || _end != null) {
        _start = date;
        _end = null;
      } else if (date.isBefore(_start!)) {
        _end = _start;
        _start = date;
      } else {
        _end = date;
      }
    });
  }
  void _move(int delta) {
    final next = DateTime(_month.year, _month.month + delta);
    if (next.year < 2000 || next.year > 2100) return;
    setState(() => _month = next);
  }
  @override
  Widget build(BuildContext context) {
    final local = MaterialLocalizations.of(context);
    final offset = _month.weekday % 7;
    final days = DateUtils.getDaysInMonth(_month.year, _month.month);
    final today = DateUtils.dateOnly(DateTime.now());
    final complete = _start != null && _end != null;
    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
      backgroundColor: Colors.white,
      elevation: 16,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      clipBehavior: Clip.antiAlias,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 390),
        child: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Container(
              padding: const EdgeInsets.fromLTRB(16, 14, 8, 14),
              decoration: const BoxDecoration(gradient: LinearGradient(colors: [blue, navy])),
              child: Row(children: [
                const Icon(Icons.calendar_month_rounded, color: Colors.white, size: 28),
                const SizedBox(width: 10),
                const Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('Performance period', style: TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w800)),
                  Text('Select start and end dates', style: TextStyle(color: Color(0xFFE0EAED), fontSize: 12)),
                ])),
                IconButton(tooltip: 'Close', onPressed: () => Navigator.pop(context), icon: const Icon(Icons.close, color: Colors.white)),
              ]),
            ),
            Padding(
              padding: const EdgeInsets.all(12),
              child: Column(children: [
                Row(children: [
                  Expanded(child: _dateBox('From', _start, local)),
                  const SizedBox(width: 8),
                  Expanded(child: _dateBox('To', _end, local)),
                ]),
                const SizedBox(height: 10),
                Row(children: [
                  IconButton(tooltip: 'Previous month', onPressed: () => _move(-1), icon: const Icon(Icons.chevron_left_rounded, color: navy)),
                  Expanded(child: Text(local.formatMonthYear(_month), textAlign: TextAlign.center, style: const TextStyle(color: navy, fontSize: 15, fontWeight: FontWeight.w800))),
                  IconButton(tooltip: 'Next month', onPressed: () => _move(1), icon: const Icon(Icons.chevron_right_rounded, color: navy)),
                ]),
                Row(children: [for (final day in ['S','M','T','W','T','F','S']) Expanded(child: Center(child: Text(day, style: const TextStyle(color: blue, fontWeight: FontWeight.w700, fontSize: 12))))]),
                const SizedBox(height: 7),
                for (var week = 0; week < (offset + days + 6) ~/ 7; week++)
                  Row(children: [for (var col = 0; col < 7; col++) Expanded(child: _day(week * 7 + col - offset + 1, days, today))]),
                const SizedBox(height: 12),
                Row(children: [
                  Expanded(child: OutlinedButton(onPressed: () => Navigator.pop(context), style: OutlinedButton.styleFrom(foregroundColor: navy, minimumSize: const Size(0, 44)), child: const Text('Cancel'))),
                  const SizedBox(width: 10),
                  Expanded(child: FilledButton(onPressed: complete ? () => Navigator.pop(context, DateTimeRange(start: _start!, end: _end!)) : null, style: FilledButton.styleFrom(backgroundColor: navy, foregroundColor: Colors.white, minimumSize: const Size(0, 44)), child: const Text('Apply'))),
                ]),
              ]),
            ),
          ]),
        ),
      ),
    );
  }
  Widget _dateBox(String title, DateTime? value, MaterialLocalizations local) => Container(
    padding: const EdgeInsets.all(10),
    decoration: BoxDecoration(color: const Color(0xFFF4F8F9), borderRadius: BorderRadius.circular(12), border: Border.all(color: const Color(0xFFC5D3D7))),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(title, style: const TextStyle(color: blue, fontSize: 11, fontWeight: FontWeight.w700)),
      const SizedBox(height: 4),
      Text(value == null ? 'Select date' : local.formatCompactDate(value), style: const TextStyle(color: navy, fontWeight: FontWeight.w700, fontSize: 13)),
    ]),
  );
  Widget _day(int day, int days, DateTime today) {
    if (day < 1 || day > days) return const SizedBox(height: 39);
    final date = DateTime(_month.year, _month.month, day);
    final endpoint = DateUtils.isSameDay(date, _start) || DateUtils.isSameDay(date, _end);
    final inside = _start != null && _end != null && date.isAfter(_start!) && date.isBefore(_end!);
    final isToday = DateUtils.isSameDay(date, today);
    return SizedBox(height: 39, child: Material(
      color: inside ? const Color(0xFFE4ECEF) : Colors.transparent,
      child: InkWell(
        onTap: () => _select(date),
        borderRadius: BorderRadius.circular(30),
        child: Center(child: Container(
          width: 33, height: 33,
          alignment: Alignment.center,
          decoration: BoxDecoration(shape: BoxShape.circle, color: endpoint ? navy : Colors.transparent, border: isToday && !endpoint ? Border.all(color: blue) : null),
          child: Text('$day', style: TextStyle(color: endpoint ? Colors.white : navy, fontSize: 13, fontWeight: endpoint ? FontWeight.w800 : FontWeight.w500)),
        )),
      ),
    ));
  }
}

import 'dart:async';
import '../../models/performance/performance_model.dart';
import '../../screens/shared/context_ext.dart';
import '../../utils/constants.dart';
import '../../utils/json.dart';
import '../text_fields/form_field_spec.dart';

import 'package:flutter/material.dart';

import '../../models/base_model.dart';
import '../app_bars/page_header.dart';
import '../common/design_variant.dart';
import 'resource_config.dart';
import 'resource_page_admin.dart' as admin;
import 'resource_page_caretaker.dart' as caretaker;
import '../../api/api_exception.dart';
import '../../models/notifications/notification_model.dart';
import '../../utils/app_colors.dart';
import '../../utils/helpers.dart';
import '../app_bars/section_header.dart';
import '../cards/record_card.dart';
import '../common/filter_pill.dart';
import '../common/status_chip.dart';
import '../loaders/state_views.dart';
import 'inbox_widgets.dart';
import 'resource_detail.dart';

/// Builders below are used by the caretaker design only.
typedef ResourceListHeaderBuilder = Widget Function(
    BuildContext context,
    TextEditingController searchController,
    VoidCallback onSearchChanged,
    Future<void> Function() onRefresh,
    int? totalCount,
    int? visibleCount,
    Widget filters,
    );

typedef ResourceInlineFiltersBuilder = Widget Function(
    BuildContext context,
    List<String> labels,
    String? selected,
    ValueChanged<String> onSelected,
    );

typedef ResourceEmptyBuilder = Widget Function(
    BuildContext context,
    String query,
    String? filter,
    int totalCount,
    );

/// List page of a resource; see [useCaretakerDesign] for which design is shown.
class ResourcePage<T extends BaseModel> extends StatelessWidget {
  const ResourcePage({
    super.key,
    required this.config,
    this.performanceDesign = false,
    this.inlineFilters = const {},
    this.headerBuilder,
    this.inlineFiltersBuilder,
    this.emptyBuilder,
    this.recordBuilder,
  });

  final ResourceConfig<T> config;
  final bool performanceDesign;
  final Map<String, FutureOr<List<T>> Function(List<T>)> inlineFilters;
  final ResourceListHeaderBuilder? headerBuilder;
  final ResourceInlineFiltersBuilder? inlineFiltersBuilder;
  final ResourceEmptyBuilder? emptyBuilder;
  final Widget Function(BuildContext, T, VoidCallback)? recordBuilder;

  @override
  Widget build(BuildContext context) => (performanceDesign || (T == PerformanceModel && context.isAdmin))
      ? _PerformanceResourcePage<T>(config: config, performanceDesign: true)
      : useCaretakerDesign(context)
      ? caretaker.ResourcePage<T>(
    config: config,
    inlineFilters: inlineFilters,
    headerBuilder: headerBuilder,
    inlineFiltersBuilder: inlineFiltersBuilder,
    emptyBuilder: emptyBuilder,
    recordBuilder: recordBuilder,
  )
      : admin.ResourcePage<T>(config: config);
}

/// A [ResourcePage] opened as its own route.
class ResourceScreen<T extends BaseModel> extends StatelessWidget {
  const ResourceScreen({super.key, required this.config});

  final ResourceConfig<T> config;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: PageAppBar(config.title),
    body: SafeArea(child: ResourcePage<T>(config: config)),
  );
}

/// Searchable mobile list of cards with filter chips and a floating button.
class _PerformanceResourcePage<T extends BaseModel> extends StatefulWidget {
  const _PerformanceResourcePage({super.key, required this.config, this.performanceDesign = false});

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
            trailing: count == null ? null : TonalPill('$count records'),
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
        if (context.isAdmin) ...[
        SearchFilterBar(
          controller: _search, hintText: widget.performanceDesign ? 'Search performance...' : 'Search...',
          onChanged: (_) => setState(() => _visible = _pageSize), onRefresh: _reload,
          options: [
          if (_config.filters.isNotEmpty) SearchFilterOption(label: 'All', selected: _filter == null, onTap: _clearFilter),
          for (final filter in _config.filters)
            SearchFilterOption(label: filter.label, activeLabel: _filter == filter.label ? (_selectedLabel ?? filter.label) : filter.label, selected: _filter == filter.label, onTap: () => _applyFilter(filter), icon: _performanceIcon(filter.label)),
          ],
        ),
        ] else ...[
        if (_config.filters.isNotEmpty) ...[
          _performanceFilters(),
          const SizedBox(height: 14),
        ],
        if (widget.performanceDesign) _performanceSearch() else TextField(
          controller: _search,
          decoration: InputDecoration(
            hintText: 'Search',
            prefixIcon: const Icon(Icons.search_rounded),
            suffixIcon: IconButton(
              tooltip: 'Refresh',
              icon: const Icon(Icons.refresh_rounded),
              onPressed: _reload,
            ),
          ),
          onChanged: (_) => setState(() => _visible = _pageSize),
        ),
        ],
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
          trailing: count == null ? null : TonalPill('$count records'),
        ),
      ],
    );
  }

  static const _navy = Color(0xFF22414B);
  static const _blue = Color(0xFF587F87);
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
        BoxShadow(color: Color(0x5522414B), blurRadius: 20, offset: Offset(0, 9)),
        BoxShadow(color: Color(0x18326370), blurRadius: 5, offset: Offset(0, 2)),
      ],
    ),
    child: ClipRRect(
      borderRadius: BorderRadius.circular(18),
      child: AspectRatio(
        aspectRatio: 1.95,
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
      boxShadow: const [BoxShadow(color: Color(0x4022414B), blurRadius: 8, offset: Offset(0, 4))],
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
      const gap = 10.0;
      // Two balanced rows on compact screens; one full-width row on wider screens.
      final columns = constraints.maxWidth < 360 || (_selectedLabel?.length ?? 0) > 14 ? 2 : labels.length;
      final width = (constraints.maxWidth - gap * (columns - 1)) / columns;
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Wrap(
          spacing: gap,
          runSpacing: 10,
          children: [
            for (var i = 0; i < labels.length; i++)
              SizedBox(
                width: width,
                height: 46,
                child: FilterPill(
                  label: _filter == labels[i] ? (_selectedLabel ?? labels[i]) : labels[i],
                  icon: (i == 0 && _filter == null) || _filter == labels[i]
                      ? Icons.check_rounded : i == 0 ? Icons.grid_view_rounded : _performanceIcon(labels[i]),
                  selected: i == 0 ? _filter == null : _filter == labels[i],
                  margin: EdgeInsets.zero,
                  onTap: i == 0 ? _clearFilter : () => _applyFilter(_config.filters[i - 1]),
                ),
              ),
          ],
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
        final range = await showDateRangePicker(
          context: context,
          firstDate: DateTime(2000), lastDate: DateTime(2100),
          initialDateRange: _selectedPeriod,
          helpText: 'Select performance period',
          saveText: 'Apply',
          builder: (context, child) => Theme(
            data: Theme.of(context).copyWith(
              colorScheme: Theme.of(context).colorScheme.copyWith(
                primary: _navy, onPrimary: Colors.white,
                surface: const Color(0xFFF6F9FA), onSurface: _navy,
                secondaryContainer: const Color(0xFFC9D9DD),
                onSecondaryContainer: _navy,
              ),
              datePickerTheme: const DatePickerThemeData(
                backgroundColor: Color(0xFFF6F9FA),
                headerBackgroundColor: Color(0xFF22414B),
                headerForegroundColor: Colors.white,
                rangeSelectionBackgroundColor: Color(0xFFC9D9DD),
                rangePickerShape: RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(22))),
              ),
            ), child: child!,
          ),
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
          decoration: const BoxDecoration(gradient: LinearGradient(colors: [Color(0xFF396C77), _navy])),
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
      color: selected ? const Color(0xFFE0EAEC) : const Color(0xFFF6F9FA),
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
    final radius = BorderRadius.circular(15);
    return Row(
      children: [
        Expanded(
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: radius,
              gradient: const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0xFFF6F9FA), Color(0xFFE0E8EA)],
              ),
              boxShadow: const [
                BoxShadow(color: Color(0x1A1D3740), blurRadius: 9, offset: Offset(0, 4)),
              ],
            ),
            child: TextField(
              controller: _search,
              textInputAction: TextInputAction.search,
              onChanged: (_) => setState(() => _visible = _pageSize),
              decoration: InputDecoration(
                hintText: 'Search performance reports...',
                hintStyle: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: AppColors.textMuted,
                ),
                filled: false,
                constraints: const BoxConstraints(minHeight: 51),
                contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                prefixIcon: Padding(
                  padding: const EdgeInsetsDirectional.fromSTEB(8, 7, 10, 7),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: const Color(0xFFC0D2D6),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const SizedBox(width: 34, height: 34,
                      child: Icon(Icons.search_rounded, color: AppColors.primaryDark, size: 21),
                    ),
                  ),
                ),
                prefixIconConstraints: const BoxConstraints(minWidth: 52),
                enabledBorder: OutlineInputBorder(
                  borderRadius: radius,
                  borderSide: const BorderSide(color: Color(0xFFA3BAC0), width: 1.3),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: radius,
                  borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: 10),
        Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF376975), AppColors.primary, AppColors.primaryDark],
              stops: [0, 0.45, 1],
            ),
            border: Border.all(color: Colors.white, width: 1.5),
            boxShadow: const [
              BoxShadow(color: AppColors.primaryDark, offset: Offset(0, 3)),
              BoxShadow(color: Color(0x33326370), blurRadius: 8, offset: Offset(0, 5)),
            ],
          ),
          child: Material(
            type: MaterialType.transparency,
            shape: const CircleBorder(),
            clipBehavior: Clip.antiAlias,
            child: IconButton(
              tooltip: 'Refresh performance',
              onPressed: _reload,
              icon: const Icon(Icons.refresh_rounded, color: Colors.white, size: 21),
            ),
          ),
        ),
      ],
    );
  }

  Widget _performanceHeading(int? count) => Container(
    margin: const EdgeInsets.only(top: 8, bottom: 10), padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(color: const Color(0xFFEFF4F5), borderRadius: BorderRadius.circular(12), border: Border.all(color: _blue)),
    child: Row(children: [const Icon(Icons.insights_outlined, color: _navy), const SizedBox(width: 8), const Expanded(child: Text('Performance Records', style: TextStyle(color: _navy, fontWeight: FontWeight.w700))), if (count != null) TonalPill(count == 1 ? '1 record' : '$count records')]),
  );

  Widget _performanceError(String error) => Container(
    padding: const EdgeInsets.all(20), decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: const Color(0xFFDBE4E6)), boxShadow: const [BoxShadow(color: Color(0x1822414B), blurRadius: 10, offset: Offset(0, 4))]),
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
            return Material(color: selected ? const Color(0xFFE0EAEC) : const Color(0xFFF4F7F8), borderRadius: BorderRadius.circular(12), child: ListTile(
              leading: const CircleAvatar(backgroundColor: Color(0xFFC9D9DD), child: Icon(Icons.person_outline_rounded, color: Color(0xFF22414B))),
              title: Text(option.label, style: const TextStyle(color: Color(0xFF22414B), fontWeight: FontWeight.w600)),
              trailing: Icon(selected ? Icons.check_circle_rounded : Icons.chevron_right_rounded, color: const Color(0xFF326370)),
              onTap: () => Navigator.pop(context, option),
            ));
          },
        ));
      },
    ),
  ]);
}

/// Filter menu for the leading button in a caretaker search toolbar.
class CaretakerFilterMenu extends StatelessWidget {
  const CaretakerFilterMenu({
    super.key,
    required this.label,
    required this.options,
    required this.selected,
    required this.onSelected,
    required this.optionIcons,
    this.displayLabels = const {},
  });

  final String label;
  final List<String> options;
  final String? selected;
  final ValueChanged<String> onSelected;
  final Map<String, IconData> optionIcons;
  final Map<String, String> displayLabels;

  @override
  Widget build(BuildContext context) {
    final active = selected ?? 'All';
    return PopupMenuButton<String>(
      tooltip: '$label: ${displayLabels[active] ?? active}',
      position: PopupMenuPosition.under,
      offset: const Offset(0, 6),
      padding: EdgeInsets.zero,
      color: Colors.white,
      surfaceTintColor: Colors.transparent,
      elevation: 4,
      constraints: const BoxConstraints(minWidth: 208, maxWidth: 260),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: AppColors.tonalBorder),
      ),
      onSelected: onSelected,
      itemBuilder: (_) => options.map((option) {
        final isSelected = option == active;
        return PopupMenuItem<String>(
          value: option,
          padding: const EdgeInsets.symmetric(horizontal: 6),
          child: Semantics(
            selected: isSelected,
            child: Ink(
              decoration: BoxDecoration(
                color: isSelected ? AppColors.tonal : Colors.transparent,
                borderRadius: BorderRadius.circular(8),
              ),
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  minHeight: kMinInteractiveDimension,
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 8,
                  ),
                  child: Row(
                    children: [
                      Icon(
                        optionIcons[option] ?? Icons.label_outline,
                        color: AppColors.primaryDark,
                        size: 18,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          displayLabels[option] ?? option,
                          style: const TextStyle(color: AppColors.text),
                        ),
                      ),
                      const SizedBox(width: 8),
                      SizedBox(
                        width: 18,
                        child: isSelected
                            ? const Icon(
                                Icons.check_rounded,
                                color: AppColors.primaryDark,
                                size: 18,
                              )
                            : null,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      }).toList(),
      child: Container(
        width: _caretakerToolbarButtonSize,
        height: _caretakerToolbarButtonSize,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected == null ? Colors.white : AppColors.tonal,
          borderRadius: BorderRadius.circular(13),
          border: Border.all(
            color: selected == null ? AppColors.tonalBorder : AppColors.primary,
          ),
        ),
        child: const Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.tune_rounded, color: AppColors.primaryDark, size: 18),
            Icon(
              Icons.keyboard_arrow_down_rounded,
              color: AppColors.primaryDark,
              size: 16,
            ),
          ],
        ),
      ),
    );
  }
}

const double _caretakerToolbarButtonSize = 48;

/// The one-line filter, search and refresh layout for caretaker lists.
class CaretakerSearchToolbar extends StatelessWidget {
  const CaretakerSearchToolbar({
    super.key,
    required this.filter,
    required this.controller,
    required this.searchHint,
    required this.onSearchChanged,
    required this.refreshLabel,
    required this.onRefresh,
  });

  final Widget filter;
  final TextEditingController controller;
  final String searchHint;
  final VoidCallback onSearchChanged;
  final String refreshLabel;
  final Future<void> Function() onRefresh;

  @override
  Widget build(BuildContext context) {
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(13),
      borderSide: const BorderSide(color: AppColors.tonalBorder),
    );

    return Row(
      children: [
        filter,
        const SizedBox(width: 8),
        Expanded(
          child: TextField(
            controller: controller,
            textInputAction: TextInputAction.search,
            onChanged: (_) => onSearchChanged(),
            decoration: InputDecoration(
              hintText: searchHint,
              prefixIcon: const Icon(
                Icons.search_rounded,
                color: AppColors.textMuted,
                size: 20,
              ),
              prefixIconConstraints: const BoxConstraints(minWidth: 38),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 10,
                vertical: 12,
              ),
              constraints: const BoxConstraints(
                minHeight: _caretakerToolbarButtonSize,
              ),
              filled: true,
              fillColor: Colors.white,
              enabledBorder: border,
              focusedBorder: border.copyWith(
                borderSide: const BorderSide(
                  color: AppColors.primary,
                  width: 1.5,
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: 8),
        _CaretakerToolbarRefresh(label: refreshLabel, onRefresh: onRefresh),
      ],
    );
  }
}

class _CaretakerToolbarRefresh extends StatefulWidget {
  const _CaretakerToolbarRefresh({
    required this.label,
    required this.onRefresh,
  });

  final String label;
  final Future<void> Function() onRefresh;

  @override
  State<_CaretakerToolbarRefresh> createState() => _CaretakerToolbarRefreshState();
}

class _CaretakerToolbarRefreshState extends State<_CaretakerToolbarRefresh>
    with SingleTickerProviderStateMixin {
  late final AnimationController _spin = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 850),
  );
  bool _refreshing = false;

  Future<void> _refresh() async {
    if (_refreshing) return;
    setState(() => _refreshing = true);
    if (!MediaQuery.disableAnimationsOf(context)) _spin.repeat();
    try {
      await widget.onRefresh();
    } finally {
      if (mounted) {
        _spin.reset();
        setState(() => _refreshing = false);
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
    const shape = CircleBorder(
      side: BorderSide(color: Color(0xFFBBA9D0), width: 1.2),
    );

    return Tooltip(
      message: widget.label,
      child: DecoratedBox(
        decoration: const BoxDecoration(
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: Color(0xFFDED5EA),
              offset: Offset(0, 3),
              spreadRadius: 0.5,
            ),
            BoxShadow(
              color: Color(0x248B71B6),
              offset: Offset(0, 4),
              blurRadius: 7,
            ),
          ],
        ),
        child: Material(
          color: Colors.white,
          shape: shape,
          clipBehavior: Clip.antiAlias,
          child: SizedBox.square(
            dimension: _caretakerToolbarButtonSize,
            child: IconButton(
              padding: EdgeInsets.zero,
              color: const Color(0xFF795FA2),
              disabledColor: const Color(0xFF795FA2),
              onPressed: _refreshing ? null : _refresh,
              icon: RotationTransition(
                turns: _spin,
                child: const Icon(Icons.refresh_rounded, size: 22),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

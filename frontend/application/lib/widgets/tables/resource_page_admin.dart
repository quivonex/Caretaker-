import 'package:flutter/material.dart' hide Text;

import '../../l10n/tr_text.dart';
import '../../api/api_exception.dart';
import '../../models/base_model.dart';
import '../../models/notifications/notification_model.dart';
import '../../utils/app_colors.dart';
import '../../utils/helpers.dart';
import '../../screens/shared/context_ext.dart';
import '../app_bars/page_header.dart';
import '../app_bars/section_header.dart';
import '../cards/record_card.dart';
import '../common/filter_pill.dart';
import '../common/status_chip.dart';
import '../loaders/state_views.dart';
import 'inbox_widgets.dart';
import 'resource_config.dart';
import 'resource_detail.dart';

/// Searchable mobile list of cards with filter chips and a floating button.
class ResourcePage<T extends BaseModel> extends StatefulWidget {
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

  final dynamic inlineFilters;

  final dynamic headerBuilder;

  final dynamic inlineFiltersBuilder;

  final dynamic emptyBuilder;

  final dynamic recordBuilder;

  @override
  State<ResourcePage<T>> createState() => _ResourcePageState<T>();
}

class _ResourcePageState<T extends BaseModel> extends State<ResourcePage<T>> {
  static const int _pageSize = 100;

  late final ResourceConfig<T> _config = widget.config;
  late Loader<T> _loader = _config.load;
  String? _filter;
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
      setState(() => _items = items);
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
                            colors: [Color(0xFF1F3E3B), Color(0xFF2A6760)],
                          ),
                          borderRadius: BorderRadius.all(Radius.circular(32)),
                          boxShadow: [
                            BoxShadow(
                              color: Color(0x40255953),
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
          _performanceHero(_filter == null ? _items?.length : null)
        else
          Text(
            _config.notice ??
                'View and manage your ${_config.title.toLowerCase()}.',
            style: textTheme.bodyLarge?.copyWith(color: AppColors.textMuted),
          ),
        const SizedBox(height: 14),
        if (context.isAdmin) ...[
        SearchFilterBar(
          controller: _search, hintText: 'Search...',
          onChanged: (_) => setState(() => _visible = _pageSize), onRefresh: _reload,
          options: [
          if (_config.filters.isNotEmpty) SearchFilterOption(label: 'All', selected: _filter == null, onTap: _clearFilter),
          for (final filter in _config.filters)
            SearchFilterOption(label: filter.label, activeLabel: filter.label, selected: _filter == filter.label, onTap: () => _applyFilter(filter)),
          ],
        ),
        ] else ...[
        if (_config.filters.isNotEmpty) ...[
          widget.performanceDesign
              ? SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  clipBehavior: Clip.none,
                  child: Row(
                    children: [
                      FilterPill(
                          label: 'All',
                          selected: _filter == null,
                          onTap: _clearFilter),
                      for (final filter in _config.filters)
                        FilterPill(
                            label: filter.label,
                            icon: _performanceIcon(filter.label),
                            selected: _filter == filter.label,
                            onTap: () => _applyFilter(filter)),
                    ],
                  ),
                )
              : UnderlineTabs(
                  labels: [
                    'All',
                    for (final filter in _config.filters) filter.label,
                  ],
                  selected: _filter ?? 'All',
                  onSelected: (label) {
                    if (label == 'All') {
                      _clearFilter();
                    } else {
                      _applyFilter(_config.filters
                          .firstWhere((f) => f.label == label));
                    }
                  },
                ),
          const SizedBox(height: 14),
        ],
        if (widget.performanceDesign) _performanceSearch() else TextField(
          controller: _search,
          decoration: InputDecoration(
            hintText: tr('Search'),
            prefixIcon: const Icon(Icons.search_rounded),
            suffixIcon: IconButton(
              tooltip: tr('Refresh'),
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

  static const _navy = Color(0xFF0A4F49);
  static const _blue = Color(0xFF2BAE9F);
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
      boxShadow: const [BoxShadow(color: Color(0x400A4F49), blurRadius: 14, offset: Offset(0, 6))],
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
      gradient: const LinearGradient(colors: [Color(0xFF317870), _navy]),
      borderRadius: BorderRadius.circular(12), border: Border.all(color: _blue, width: 2),
      boxShadow: const [BoxShadow(color: Color(0x400A4F49), blurRadius: 8, offset: Offset(0, 4))],
    ),
    padding: const EdgeInsets.all(2),
    child: Material(color: Colors.transparent, child: InkWell(onTap: onTap, borderRadius: BorderRadius.circular(9), child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
      decoration: BoxDecoration(borderRadius: BorderRadius.circular(9), border: Border.all(color: Colors.white)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [Icon(icon, color: Colors.white, size: 19), const SizedBox(width: 7), Text(label, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700))]),
    ))),
  );

  Widget _performanceSearch() => Container(
    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14), border: Border.all(color: _blue), boxShadow: const [BoxShadow(color: Color(0x220A4F49), blurRadius: 6, offset: Offset(0, 3))]),
    child: TextField(controller: _search, onChanged: (_) => setState(() => _visible = _pageSize), decoration: InputDecoration(
      hintText: tr('Search performance...'), prefixIcon: const Icon(Icons.search_rounded, color: _navy),
      border: InputBorder.none, enabledBorder: InputBorder.none, focusedBorder: InputBorder.none,
      suffixIcon: Padding(padding: const EdgeInsets.all(4), child: Material(color: _navy, borderRadius: BorderRadius.circular(10), child: IconButton(tooltip: tr('Refresh'), onPressed: _reload, icon: const Icon(Icons.refresh_rounded, color: Colors.white)))),
    )),
  );

  Widget _performanceHeading(int? count) => Container(
    margin: const EdgeInsets.only(top: 8, bottom: 10), padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(color: const Color(0xFFEFF5F4), borderRadius: BorderRadius.circular(12), border: Border.all(color: _blue)),
    child: Row(children: [const Icon(Icons.insights_outlined, color: _navy), const SizedBox(width: 8), const Expanded(child: Text('Performance records', style: TextStyle(color: _navy, fontWeight: FontWeight.w700))), if (count != null) TonalPill('$count records')]),
  );

  Widget _performanceError(String error) => Container(
    padding: const EdgeInsets.all(20), decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: const Color(0xFFDBE6E5)), boxShadow: const [BoxShadow(color: Color(0x180A4F49), blurRadius: 10, offset: Offset(0, 4))]),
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

/// A [ResourcePage] as a screen of its own.
class ResourceScreen<T extends BaseModel> extends StatelessWidget {
  const ResourceScreen({super.key, required this.config});

  final ResourceConfig<T> config;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: PageAppBar(config.title),
    body: SafeArea(
      child: ResourcePage<T>(config: config, performanceDesign: false),
    ),
  );
}


import 'dart:async';

import 'package:flutter/material.dart' hide Text;

import '../../l10n/tr_text.dart';
import '../../api/api_exception.dart';
import '../../models/base_model.dart';
import '../../utils/app_colors.dart';
import '../../utils/helpers.dart';
import '../app_bars/page_header.dart';
import '../app_bars/section_header.dart';
import '../cards/record_card_caretaker.dart';
import '../common/filter_pill.dart';
import '../common/status_chip.dart';
import '../loaders/state_views.dart';
import 'inbox_widgets.dart';
import 'resource_config.dart';
import 'resource_detail.dart';

typedef ResourceListHeaderBuilder =
    Widget Function(
      BuildContext context,
      TextEditingController searchController,
      VoidCallback onSearchChanged,
      Future<void> Function() onRefresh,
      int? totalCount,
      int? visibleCount,
      Widget filters,
    );

typedef ResourceInlineFiltersBuilder =
    Widget Function(
      BuildContext context,
      List<String> labels,
      String? selected,
      ValueChanged<String> onSelected,
    );

typedef ResourceEmptyBuilder =
    Widget Function(
      BuildContext context,
      String query,
      String? filter,
      int totalCount,
    );

/// Searchable mobile list of cards with filter chips and a floating button.
class ResourcePage<T extends BaseModel> extends StatefulWidget {
  const ResourcePage({
    super.key,
    required this.config,
    this.inlineFilters = const {},
    this.headerBuilder,
    this.inlineFiltersBuilder,
    this.emptyBuilder,
    this.recordBuilder,
  });

  final ResourceConfig<T> config;
  final Map<String, FutureOr<List<T>> Function(List<T>)> inlineFilters;
  final ResourceListHeaderBuilder? headerBuilder;
  final ResourceInlineFiltersBuilder? inlineFiltersBuilder;
  final ResourceEmptyBuilder? emptyBuilder;
  final Widget Function(BuildContext, T, VoidCallback)? recordBuilder;

  @override
  State<ResourcePage<T>> createState() => _ResourcePageState<T>();
}

class _ResourcePageState<T extends BaseModel> extends State<ResourcePage<T>> {
  static const int _pageSize = 100;

  late final ResourceConfig<T> _config = widget.config;
  late Loader<T> _loader = _config.load;
  String? _filter;
  List<T>? _items;
  int? _totalCount;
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

  Future<void> _loadUnread(int request) async {
    final inbox = _config.inbox;
    if (inbox == null) return;
    try {
      final unread = await inbox.unread();
      if (!mounted || request != _request) return;
      setState(() => _unread = unread.length);
    } catch (_) {
      // The count stays unknown; the list shows its own errors.
    }
  }

  Future<void> _reload() async {
    final request = ++_request;
    final inlineFilter = widget.inlineFilters[_filter];
    setState(() {
      _items = null;
      _error = null;
      _unread = null;
    });
    _loadUnread(request);
    try {
      final items = await _loader();
      if (!mounted || request != _request) return;
      final filtered = inlineFilter == null ? items : await inlineFilter(items);
      if (!mounted || request != _request) return;
      setState(() {
        _totalCount = items.length;
        _items = filtered;
      });
    } catch (error) {
      if (!mounted || request != _request) return;
      setState(
        () => _error = error is ApiException
            ? error.message
            : 'Something went wrong.',
      );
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

  void _selectInlineFilter(String label) {
    if (_filter == label) return;
    _loader = _config.load;
    _filter = label;
    _visible = _pageSize;
    _reload();
  }

  void _clearFilter() {
    _loader = _config.load;
    _filter = null;
    _visible = _pageSize;
    _reload();
  }

  void _onSearchChanged() => setState(() => _visible = _pageSize);

  Widget _inlineFilterBar() {
    if (widget.inlineFilters.isEmpty) return const SizedBox.shrink();

    final labels = ['All', ...widget.inlineFilters.keys];
    final customBuilder = widget.inlineFiltersBuilder;
    if (customBuilder != null) {
      return customBuilder(context, labels, _filter, (label) {
        if (label == 'All') {
          if (_filter != null) _clearFilter();
        } else if (widget.inlineFilters.containsKey(label)) {
          _selectInlineFilter(label);
        }
      });
    }
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var i = 0; i < labels.length; i++) ...[
              if (i > 0) const SizedBox(width: 8),
              Expanded(
                child: _inlineFilterChip(
                  labels[i],
                  selected: i == 0 ? _filter == null : _filter == labels[i],
                  onTap: i == 0
                      ? () {
                          if (_filter != null) _clearFilter();
                        }
                      : () => _selectInlineFilter(labels[i]),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _inlineFilterChip(
    String label, {
    required bool selected,
    required VoidCallback onTap,
  }) {
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(13),
      side: BorderSide(
        color: selected ? AppColors.primary : AppColors.tonalBorder,
      ),
    );

    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: selected ? AppColors.primary : AppColors.surface,
        shape: shape,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          overlayColor: const WidgetStatePropertyAll(Color(0x222BAE9F)),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 9),
              child: Center(
                child: Text(
                  label,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(
                    color: selected ? Colors.white : AppColors.textMuted,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _runListAction(ListAction action) async {
    final changed = await action.run(context);
    if (changed && mounted) _reload();
  }

  /// Intro text, filters, search field and section title above the records.
  Widget _header(int? count) {
    final textTheme = Theme.of(context).textTheme;
    final inbox = _config.inbox;
    // An inbox has no floating button, so every action is a chip.
    final secondary = _config.listActions.skip(inbox == null ? 1 : 0).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          _config.notice ??
              (inbox == null
                  ? 'View and manage your ${_config.title.toLowerCase()}.'
                  : 'Updates and announcements sent to you.'),
          style: textTheme.bodyLarge?.copyWith(color: AppColors.textMuted),
        ),
        const SizedBox(height: 10),
        if (inbox != null)
          InboxHero(
            unreadCount: _unread,
            types: inbox.types,
            type: _type,
            unreadOnly: _unreadOnly,
            onType: (value) => _filterInbox(inbox, type: value),
            onUnreadOnly: (value) => _filterInbox(inbox, unreadOnly: value),
            onRefresh: _reload,
            onMarkAllRead: _unread == null || _unread == 0
                ? null
                : () => _runListAction(
                    ListAction('', Icons.done_all, inbox.markAllRead),
                  ),
          )
        else if (_config.filters.isNotEmpty) ...[
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            clipBehavior: Clip.none,
            child: Row(
              children: [
                FilterPill(
                  label: 'All',
                  selected: _filter == null,
                  onTap: _clearFilter,
                ),
                for (final filter in _config.filters)
                  FilterPill(
                    label: filter.label,
                    selected: _filter == filter.label,
                    onTap: () => _applyFilter(filter),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 10),
        ],
        if (inbox == null)
          TextField(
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
            onChanged: (_) => _onSearchChanged(),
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
        SectionHeader(
          _config.title,
          icon: _config.icon,
          trailing: count == null ? null : TonalPill('$count records'),
        ),
        _inlineFilterBar(),
      ],
    );
  }

  Widget _card(T item) {
    final custom = widget.recordBuilder;
    if (custom != null)
      return custom(context, item, () {
        _open(item);
      });
    final inbox = _config.inbox;
    if (inbox != null) {
      return InboxCard(
        title: _config.titleOf(item),
        type: inbox.typeLabel(item),
        date: inbox.dateLabel(item),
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
    final shown = all?.take(_visible).toList() ?? <T>[];
    final Widget? state;
    if (error != null) {
      state = StateCard(
        icon: Icons.wifi_off_rounded,
        title: '${_config.title} could not load',
        message: error,
        onAction: _reload,
        isError: true,
      );
    } else if (all == null) {
      state = const Padding(
        padding: EdgeInsets.symmetric(vertical: 48),
        child: LoadingView(),
      );
    } else if (all.isEmpty) {
      final query = _search.text.trim();
      state =
          widget.emptyBuilder?.call(
            context,
            query,
            _filter,
            _totalCount ?? 0,
          ) ??
          StateCard(
            icon: _config.icon,
            title: query.isEmpty
                ? _config.emptyMessage
                : 'No results for "$query".',
          );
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
                12,
                6,
                12,
                primary == null ? 18 : 86,
              ),
              // Header, then either one state card or the records.
              itemCount:
                  1 + (state != null ? 1 : shown.length + (more ? 1 : 0)),
              itemBuilder: (context, index) {
                if (index == 0) {
                  return widget.headerBuilder?.call(
                        context,
                        _search,
                        _onSearchChanged,
                        _reload,
                        _totalCount,
                        all?.length,
                        _inlineFilterBar(),
                      ) ??
                      _header(all?.length);
                }
                if (state != null) return state;
                if (index <= shown.length) return _card(shown[index - 1]);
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
            child: FloatingActionButton.extended(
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
    body: SafeArea(child: ResourcePage<T>(config: config)),
  );
}

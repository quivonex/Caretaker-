import 'package:flutter/material.dart';

import '../../api/api_exception.dart';
import '../../models/base_model.dart';
import '../../utils/app_colors.dart';
import '../../utils/helpers.dart';
import '../../utils/sort_key.dart';
import '../app_bars/page_header.dart';
import '../buttons/gradient_button.dart';
import '../cards/admin_card.dart';
import '../common/status_chip.dart';
import '../loaders/state_views.dart';
import 'list_row.dart';
import 'pager.dart';
import 'resource_config.dart';
import 'resource_detail.dart';
import 'status_tabs.dart';

/// Admin list: status tabs, search, filters, a sortable table with row
/// actions and pagination. Narrow screens show rows instead of the table.
class ResourcePage<T extends BaseModel> extends StatefulWidget {
  const ResourcePage({super.key, required this.config});

  final ResourceConfig<T> config;

  @override
  State<ResourcePage<T>> createState() => _ResourcePageState<T>();
}

class _ResourcePageState<T extends BaseModel> extends State<ResourcePage<T>> {
  late final ResourceConfig<T> _config = widget.config;
  late Loader<T> _loader = _config.load;
  final TextEditingController _search = TextEditingController();
  final ScrollController _tableScroll = ScrollController();
  String? _filter;
  String? _status;
  List<T>? _items;
  String? _error;
  String _query = '';
  int _page = 0;
  int _pageSize = 10;
  int _request = 0;

  /// Index of the sorted column; null keeps the order of the backend.
  int? _sortColumn = 0;
  bool _ascending = false;

  @override
  void initState() {
    super.initState();
    _reload();
  }

  @override
  void dispose() {
    _search.dispose();
    _tableScroll.dispose();
    super.dispose();
  }

  Future<void> _reload() async {
    final request = ++_request;
    setState(() {
      _items = null;
      _error = null;
    });
    try {
      final items = await _loader();
      if (!mounted || request != _request) return;
      setState(() => _items = items);
    } catch (error) {
      if (!mounted || request != _request) return;
      setState(() => _error =
          error is ApiException ? error.message : 'Something went wrong.');
    }
  }

  List<InfoField<T>> get _columns =>
      _config.fields.where((f) => f.column).toList();

  /// Records matching the search text.
  List<T> get _searched {
    final items = _items ?? <T>[];
    final query = _query.trim().toLowerCase();
    if (query.isEmpty) return items;
    return items.where((item) {
      final text = <String>[
        _config.titleOf(item),
        _config.subtitleOf?.call(item) ?? '',
        Fmt.label(_config.statusOf?.call(item)),
        for (final field in _config.fields) field.value(item) ?? '',
      ].join(' ').toLowerCase();
      return text.contains(query);
    }).toList();
  }

  /// Column 0 is the ID, 1 the name, then the fields and the status.
  String? _sortValue(T item, int column) {
    if (column == 0) return '${item.id}';
    if (column == 1) return _config.titleOf(item);
    final columns = _columns;
    if (column - 2 < columns.length) return columns[column - 2].value(item);
    return _config.statusOf?.call(item);
  }

  List<T> _sorted(List<T> items) {
    final column = _sortColumn;
    if (column == null) return items;
    final result = [...items];
    result.sort((a, b) {
      final int order;
      if (column == 0) {
        order = a.id.compareTo(b.id);
      } else {
        order = SortKey.compare(_sortValue(a, column), _sortValue(b, column));
      }
      return _ascending ? order : -order;
    });
    return result;
  }

  void _sort(int column, bool ascending) => setState(() {
        _sortColumn = column;
        _ascending = ascending;
        _page = 0;
      });

  Future<void> _open(T item) async {
    var changed = false;
    try {
      changed = await _config.onOpen?.call(item) ?? false;
    } catch (_) {
      // Opening the record is still possible.
    }
    if (!mounted) return;
    final acted = await showResourceDetail<T>(context, _config, item);
    if (mounted && (changed || acted)) _reload();
  }

  Future<void> _run(ItemAction<T> action, T item) async {
    final changed = await action.run(context, item);
    if (changed && mounted) _reload();
  }

  Future<void> _runList(ListAction action) async {
    final changed = await action.run(context);
    if (changed && mounted) _reload();
  }

  Future<void> _applyFilter(ListFilter<T> filter) async {
    final loader = await filter.pick(context);
    if (loader == null || !mounted) return;
    _loader = loader;
    _filter = filter.label;
    _status = null;
    _page = 0;
    _reload();
  }

  void _clearFilter() {
    _loader = _config.load;
    _filter = null;
    _status = null;
    _page = 0;
    _reload();
  }

  List<Widget> _mainButtons() => [
        for (final action in _config.listActions)
          GradientButton(
            icon: action.icon,
            label: action.label,
            onPressed: () => _runList(action),
          ),
      ];

  Widget _toolbar({required bool withButtons}) {
    final search = TextField(
      controller: _search,
      decoration: InputDecoration(
        hintText: 'Search ${_config.title.toLowerCase()}',
        prefixIcon: const Icon(Icons.search_rounded, size: 19),
        isDense: true,
        suffixIcon: _query.isEmpty
            ? null
            : IconButton(
                tooltip: 'Clear',
                icon: const Icon(Icons.close_rounded, size: 17),
                onPressed: () => setState(() {
                  _search.clear();
                  _query = '';
                  _page = 0;
                }),
              ),
      ),
      onChanged: (v) => setState(() {
        _query = v;
        _page = 0;
      }),
    );
    final tools = <Widget>[
      if (_filter != null)
        InputChip(
          label: Text('Filter: $_filter'),
          onDeleted: _clearFilter,
        ),
      if (_config.filters.isNotEmpty)
        PopupMenuButton<int>(
          tooltip: 'Filters',
          onSelected: (i) => i < 0
              ? _clearFilter()
              : _applyFilter(_config.filters[i]),
          itemBuilder: (_) => [
            const PopupMenuItem<int>(value: -1, child: Text('Show all')),
            for (var i = 0; i < _config.filters.length; i++)
              PopupMenuItem<int>(
                  value: i, child: Text(_config.filters[i].label)),
          ],
          child: Container(
            height: 42,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            decoration: BoxDecoration(
              border: Border.all(color: AppColors.border),
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.filter_list_rounded, size: 18),
                SizedBox(width: 8),
                Text('Filters',
                    style: TextStyle(
                        fontSize: 13, fontWeight: FontWeight.w600)),
              ],
            ),
          ),
        ),
      IconButton(
        tooltip: 'Refresh',
        icon: const Icon(Icons.refresh_rounded),
        onPressed: _reload,
      ),
      if (withButtons) ..._mainButtons(),
    ];
    return Padding(
      padding: const EdgeInsets.all(14),
      child: LayoutBuilder(
        builder: (context, box) => box.maxWidth >= 720
            ? Row(
                children: [
                  SizedBox(width: 320, child: search),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Wrap(
                      alignment: WrapAlignment.end,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 10,
                      runSpacing: 8,
                      children: tools,
                    ),
                  ),
                ],
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  search,
                  const SizedBox(height: 10),
                  Wrap(
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 10,
                    runSpacing: 8,
                    children: tools,
                  ),
                ],
              ),
      ),
    );
  }

  Widget _rowActions(T item) {
    final actions = [
      for (final action in _config.actions)
        if (action.visible?.call(item) ?? true) action,
    ];
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          tooltip: 'View',
          icon: const Icon(Icons.visibility_outlined,
              size: 19, color: AppColors.primary),
          onPressed: () => _open(item),
        ),
        if (actions.isNotEmpty)
          PopupMenuButton<ItemAction<T>>(
            tooltip: 'Actions',
            icon: const Icon(Icons.more_vert_rounded, size: 19),
            onSelected: (action) => _run(action, item),
            itemBuilder: (_) => [
              for (final action in actions)
                PopupMenuItem<ItemAction<T>>(
                  value: action,
                  child: Row(
                    children: [
                      Icon(action.icon,
                          size: 18,
                          color: action.danger
                              ? AppColors.danger
                              : AppColors.textMuted),
                      const SizedBox(width: 10),
                      Text(action.label,
                          style: TextStyle(
                              color: action.danger ? AppColors.danger : null)),
                    ],
                  ),
                ),
            ],
          ),
      ],
    );
  }

  Widget _table(List<T> items, double width, int page) {
    final columns = _columns;
    final hasStatus = _config.statusOf != null;
    const heading = TextStyle(
        color: AppColors.textMuted,
        fontSize: 12,
        fontWeight: FontWeight.w700);
    DataColumn column(String label) => DataColumn(
          label: Text(label, style: heading),
          onSort: _sort,
        );
    return Scrollbar(
      controller: _tableScroll,
      thumbVisibility: true,
      child: SingleChildScrollView(
        controller: _tableScroll,
        scrollDirection: Axis.horizontal,
        child: ConstrainedBox(
          constraints: BoxConstraints(minWidth: width),
          child: DataTable(
            showCheckboxColumn: false,
            sortColumnIndex: _sortColumn,
            sortAscending: _ascending,
            headingRowHeight: 46,
            dataRowMinHeight: 54,
            dataRowMaxHeight: 60,
            columnSpacing: 28,
            horizontalMargin: 18,
            dividerThickness: 0.7,
            headingRowColor:
                const WidgetStatePropertyAll<Color?>(AppColors.fieldFill),
            columns: [
              column('Sr. No.'),
              column('Name'),
              for (final field in columns) column(field.label),
              if (hasStatus) column('Status'),
              const DataColumn(label: Text('Actions', style: heading)),
            ],
            rows: [
              for (var i = 0; i < items.length; i++)
                DataRow(
                  onSelectChanged: (_) => _open(items[i]),
                  cells: [
                    DataCell(Text('${page * _pageSize + i + 1}',
                        style: const TextStyle(
                            color: AppColors.textMuted, fontSize: 12.5))),
                    DataCell(_cell(_config.titleOf(items[i]), bold: true)),
                    for (final field in columns)
                      DataCell(_cell(Fmt.text(field.value(items[i])))),
                    if (hasStatus)
                      DataCell(_config.statusOf!(items[i]) == null
                          ? const Text('-')
                          : StatusChip(_config.statusOf!(items[i])!)),
                    DataCell(_rowActions(items[i])),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _cell(String text, {bool bold = false}) => ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 240),
        child: Text(text,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
                fontSize: 13,
                fontWeight: bold ? FontWeight.w600 : FontWeight.w400)),
      );

  Widget _rows(List<T> items, int page) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < items.length; i++) ...[
            ListRow(
              srNo: page * _pageSize + i + 1,
              title: _config.titleOf(items[i]),
              subtitle: _config.subtitleOf?.call(items[i]),
              status: _config.statusOf?.call(items[i]),
              onTap: () => _open(items[i]),
            ),
            const Divider(height: 1),
          ],
        ],
      );

  /// Everything below the toolbar.
  List<Widget> _content() {
    final error = _error;
    if (error != null) {
      return [
        MessageView(
            icon: Icons.cloud_off_outlined, message: error, onAction: _reload),
      ];
    }
    if (_items == null) return const [LoadingView()];

    final searched = _searched;
    final statusOf = _config.statusOf;
    final counts = <String, int>{};
    if (statusOf != null) {
      for (final item in searched) {
        final value = statusOf(item);
        if (value != null) counts[value] = (counts[value] ?? 0) + 1;
      }
    }
    final status = _status;
    // Keep the chosen tab even when the search leaves it empty.
    if (status != null) counts.putIfAbsent(status, () => 0);
    final matching = status == null
        ? searched
        : searched.where((item) => statusOf?.call(item) == status).toList();
    final all = _sorted(matching);

    final tabs = <Widget>[
      if (counts.isNotEmpty) ...[
        const Divider(height: 1),
        StatusTabs(
          total: searched.length,
          counts: counts,
          selected: status,
          onSelected: (value) => setState(() {
            _status = value;
            _page = 0;
          }),
        ),
      ],
      const Divider(height: 1),
    ];

    if (all.isEmpty) {
      return [
        ...tabs,
        MessageView(
          icon: _config.icon,
          message: _query.isEmpty && status == null
              ? _config.emptyMessage
              : 'No matching records.',
        ),
      ];
    }
    // The list can shrink after a reload.
    final lastPage = (all.length - 1) ~/ _pageSize;
    final page = _page > lastPage ? lastPage : _page;
    final items = all.skip(page * _pageSize).take(_pageSize).toList();
    return [
      ...tabs,
      LayoutBuilder(
        builder: (context, box) => box.maxWidth >= 720
            ? _table(items, box.maxWidth, page)
            : _rows(items, page),
      ),
      const Divider(height: 1),
      Pager(
        page: page,
        pageSize: _pageSize,
        total: all.length,
        onPage: (value) => setState(() => _page = value),
        onPageSize: (value) => setState(() {
          _pageSize = value;
          _page = 0;
        }),
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    // Without a page heading the main buttons move into the toolbar.
    final hasHeading = PageHeaderScope.maybeOf(context)?.title != null;
    return RefreshIndicator(
      onRefresh: _reload,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: pagePadding(context),
        children: [
          SectionPageHeader(actions: _mainButtons()),
          if (_config.notice != null)
            Container(
              margin: const EdgeInsets.only(bottom: 14),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.tonal,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: AppColors.tonalBorder),
              ),
              child: Row(
                children: [
                  const Icon(Icons.info_outline_rounded,
                      color: AppColors.primary, size: 19),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(_config.notice!,
                        style: const TextStyle(
                            color: AppColors.primaryDark, fontSize: 13)),
                  ),
                ],
              ),
            ),
          AdminCard(
            padding: EdgeInsets.zero,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _toolbar(withButtons: !hasHeading),
                ..._content(),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// A [ResourcePage] as a screen of its own.
class ResourceScreen<T extends BaseModel> extends StatelessWidget {
  const ResourceScreen({super.key, required this.config});

  final ResourceConfig<T> config;

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: PanelAppBar(title: config.title),
        body: SafeArea(child: ResourcePage<T>(config: config)),
      );
}

import 'package:flutter/material.dart' hide Text;

import '../../l10n/tr_text.dart';
import '../../api/api_exception.dart';
import '../../models/base_model.dart';
import '../../utils/app_colors.dart';
import '../../utils/helpers.dart';
import '../loaders/state_views.dart';
import '../tables/resource_config.dart';
import '../tables/resource_detail.dart';
import 'simple_list.dart';

/// The simple list used by every [ResourceConfig] screen: counts, a search
/// field with one filter dropdown, plain cards and an add button.
class SimpleResourcePage<T extends BaseModel> extends StatefulWidget {
  const SimpleResourcePage({
    super.key,
    required this.config,
    this.recordBuilder,
    this.showCounts = true,
  });

  final ResourceConfig<T> config;
  final Widget Function(BuildContext, T, VoidCallback)? recordBuilder;
  final bool showCounts;

  @override
  State<SimpleResourcePage<T>> createState() => _SimpleResourcePageState<T>();
}

class _SimpleResourcePageState<T extends BaseModel>
    extends State<SimpleResourcePage<T>> {
  static const _pageSize = 60;

  ResourceConfig<T> get _config => widget.config;
  late Loader<T> _loader = _config.load;
  final _search = TextEditingController();
  List<T>? _items;
  String? _error;
  int _request = 0;
  int _visible = _pageSize;

  /// Server filter in use (label) and the text shown for it.
  String? _serverFilter;

  /// Client side status filter.
  String? _status;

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
    } catch (e) {
      if (!mounted || request != _request) return;
      setState(() =>
          _error = e is ApiException ? e.message : 'Something went wrong.');
    }
  }

  List<String> get _statuses {
    final of = _config.statusOf;
    if (of == null || _items == null) return const [];
    return statusCounts(_items!.map(of)).map((e) => e.key).toList();
  }

  List<T> get _filtered {
    final items = _items ?? <T>[];
    final q = _search.text.trim().toLowerCase();
    return items.where((item) {
      if (_status != null && _config.statusOf?.call(item) != _status) {
        return false;
      }
      if (q.isEmpty) return true;
      final text = <String>[
        _config.titleOf(item),
        _config.subtitleOf?.call(item) ?? '',
        Fmt.label(_config.statusOf?.call(item)),
        for (final f in _config.fields) f.value(item) ?? '',
      ].join(' ').toLowerCase();
      return text.contains(q);
    }).toList();
  }

  Future<void> _pick(int index, List<String> statuses) async {
    if (index < 0) {
      _loader = _config.load;
      _serverFilter = null;
      _status = null;
      _visible = _pageSize;
      _reload();
      return;
    }
    final filters = _config.filters;
    if (index < filters.length) {
      final f = filters[index];
      final loader = await f.pick(context);
      if (loader == null || !mounted) return;
      _loader = loader;
      _serverFilter = f.label;
      _status = null;
      _visible = _pageSize;
      _reload();
    } else {
      setState(() {
        _status = statuses[index - filters.length];
        _visible = _pageSize;
      });
    }
  }

  Future<void> _open(T item) async {
    var changed = false;
    try {
      changed = await _config.onOpen?.call(item) ?? false;
    } catch (_) {}
    if (!mounted) return;
    final acted = await Navigator.push<bool>(
      context,
      MaterialPageRoute<bool>(
        builder: (_) => ResourceDetailScreen<T>(config: _config, item: item),
      ),
    );
    if (mounted && (changed || acted == true)) _reload();
  }

  Future<void> _runAction(ListAction action) async {
    final changed = await action.run(context);
    if (changed && mounted) _reload();
  }

  Widget _header(List<T>? shown, List<String> statuses) {
    final t = Theme.of(context).textTheme;
    final items = _items;
    final secondary = _config.listActions.skip(1).toList();
    final counts = items == null || _config.statusOf == null
        ? const <MapEntry<String, int>>[]
        : statusCounts(items.map(_config.statusOf!));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_config.notice != null) ...[
          Text(_config.notice!, style: t.bodyMedium),
          const SizedBox(height: 12),
        ],
        if (widget.showCounts && items != null && items.isNotEmpty) ...[
          CountRow([
            CountItem('Total', '${items.length}'),
            for (final c in counts.take(2))
              CountItem(Fmt.label(c.key), '${c.value}',
                  color: AppColors.status(c.key.toUpperCase())),
          ]),
          const SizedBox(height: 12),
        ],
        FilterSearchBar(
          controller: _search,
          onSearch: (_) => setState(() => _visible = _pageSize),
          hint: 'Search ${_config.title.toLowerCase()}',
          onRefresh: _reload,
          activeLabel: _status != null
              ? 'Status: ${Fmt.label(_status)}'
              : _serverFilter,
          choices: [
            for (final f in _config.filters)
              FilterChoice(f.label,
                  group: 'Filter by',
                  icon: Icons.tune_rounded,
                  selected: _serverFilter == f.label),
            for (final s in statuses)
              FilterChoice(Fmt.label(s),
                  group: 'Status',
                  icon: Icons.circle,
                  selected: _status == s),
          ],
          onPick: (i) => _pick(i, statuses),
        ),
        if (secondary.isNotEmpty) ...[
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final a in secondary)
                OutlinedButton.icon(
                  onPressed: () => _runAction(a),
                  icon: Icon(a.icon, size: 18),
                  label: Text(a.label),
                ),
            ],
          ),
        ],
        Padding(
          padding: const EdgeInsets.fromLTRB(2, 16, 2, 10),
          child: Row(
            children: [
              Expanded(
                child: Text(_config.title,
                    style: t.titleMedium
                        ?.copyWith(fontWeight: FontWeight.w600)),
              ),
              if (shown != null)
                Text('${_filtered.length}', style: t.bodySmall),
            ],
          ),
        ),
      ],
    );
  }

  Widget _card(T item) {
    final builder = widget.recordBuilder;
    if (builder != null) return builder(context, item, () => _open(item));
    final facts = <MapEntry<String, String>>[];
    for (final f in _config.fields.where((f) => f.column)) {
      final v = f.value(item);
      if (v != null && v.isNotEmpty && v != '-') facts.add(MapEntry(f.label, v));
      if (facts.length == 3) break;
    }
    return SimpleRecordCard(
      title: _config.titleOf(item),
      subtitle: _config.subtitleOf?.call(item),
      status: _config.statusOf?.call(item),
      icon: _config.icon,
      facts: facts,
      onTap: () => _open(item),
    );
  }

  @override
  Widget build(BuildContext context) {
    final primary =
        _config.listActions.isEmpty ? null : _config.listActions.first;
    final statuses = _statuses;
    final all = _items == null ? null : _filtered;
    final shown = all?.take(_visible).toList();
    final more = all != null && shown != null && all.length > shown.length;

    final Widget? state;
    if (_error != null) {
      state = StateCard(
        icon: Icons.wifi_off_rounded,
        title: '${_config.title} could not load',
        message: _error,
        onAction: _reload,
        isError: true,
      );
    } else if (all == null) {
      state = const Padding(
          padding: EdgeInsets.symmetric(vertical: 48), child: LoadingView());
    } else if (all.isEmpty) {
      state = EmptyCard(
        _search.text.trim().isNotEmpty || _status != null ||
                _serverFilter != null
            ? 'Nothing matches. Try another search or filter.'
            : _config.emptyMessage,
        icon: _config.icon,
      );
    } else {
      state = null;
    }

    return Stack(
      children: [
        Positioned.fill(
          child: RefreshIndicator(
            onRefresh: _reload,
            child: ListView.builder(
              physics: const AlwaysScrollableScrollPhysics(),
              padding:
                  EdgeInsets.fromLTRB(16, 14, 16, primary == null ? 24 : 96),
              itemCount: 1 +
                  (state != null ? 1 : shown!.length + (more ? 1 : 0)),
              itemBuilder: (context, index) {
                if (index == 0) return _header(shown, statuses);
                if (state != null) return state;
                if (index <= shown!.length) return _card(shown[index - 1]);
                return TextButton(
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
              heroTag: null,
              icon: Icon(primary.icon),
              label: Text(primary.label),
              onPressed: () => _runAction(primary),
            ),
          ),
      ],
    );
  }
}

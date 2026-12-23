import 'package:flutter/material.dart' hide Text;

import '../../l10n/tr_text.dart';
import '../../api/api_exception.dart';
import '../../models/customer/customer_summary.dart';
import '../../utils/app_colors.dart';
import '../../widgets/loaders/state_views.dart';
import '../../widgets/simple/motion.dart';
import '../../widgets/simple/simple_design.dart' show SimpleCard;
import '../../widgets/simple/simple_list.dart';
import '../../widgets/tables/resource_config.dart';
import '../../widgets/tables/resource_detail.dart';
import '../shared/customer_resources.dart';

/// Filters of the customer list.
const _filters = <(String, String)>[
  ('REQUESTS', 'Has care requests'),
  ('PLANS', 'Has subscriptions'),
  ('PAYMENTS', 'Has payments'),
];

class AdminCustomersScreen extends StatefulWidget {
  const AdminCustomersScreen({super.key});

  @override
  State<AdminCustomersScreen> createState() =>
      _AdminCustomersScreenState();
}

class _AdminCustomersScreenState extends State<AdminCustomersScreen> {
  static const int _pageSize = 100;

  late final ResourceConfig<CustomerSummary> _config;
  final TextEditingController _search = TextEditingController();

  List<CustomerSummary>? _items;
  String? _error;
  int _visible = _pageSize;
  int _request = 0;
  bool _initialized = false;
  String? _filter;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initialized) {
      _initialized = true;
      _config = customerSummaryConfig(context);
      _reload();
    }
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
      final items = await _config.load();
      if (!mounted || request != _request) return;
      setState(() {
        _items = items;
      });
    } catch (error) {
      if (!mounted || request != _request) return;
      setState(() {
        _error = error is ApiException
            ? error.message
            : 'Something went wrong.';
      });
    }
  }

  List<CustomerSummary>? get _filtered {
    final items = _items;
    if (items == null) return null;

    final query = _search.text.trim().toLowerCase();
    return items.where((item) {
      switch (_filter) {
        case 'REQUESTS':
          if (item.careRequests == 0) return false;
        case 'PLANS':
          if (item.subscriptions == 0) return false;
        case 'PAYMENTS':
          if (item.payments == 0) return false;
      }
      if (query.isEmpty) return true;
      final text = <String>[
        '${item.id}',
        _config.titleOf(item),
        _config.subtitleOf?.call(item) ?? '',
        for (final field in _config.fields) field.value(item) ?? '',
      ].join(' ').toLowerCase();
      return text.contains(query);
    }).toList();
  }

  Future<void> _open(CustomerSummary item) async {
    var changed = false;
    try {
      changed = await _config.onOpen?.call(item) ?? false;
    } catch (_) {
      // The detail screen can still be opened.
    }
    if (!mounted) return;

    final acted = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => ResourceDetailScreen<CustomerSummary>(
          config: _config,
          item: item,
        ),
      ),
    );

    if (mounted && (changed || acted == true)) {
      await _reload();
    }
  }

  Widget _header() {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: FilterSearchBar(
        controller: _search,
        hint: 'Search customers',
        onSearch: (_) => setState(() => _visible = _pageSize),
        onRefresh: _reload,
        activeLabel: _filter == null
            ? null
            : _filters.firstWhere((f) => f.$1 == _filter).$2,
        choices: [
          for (final f in _filters)
            FilterChoice(f.$2, selected: _filter == f.$1),
        ],
        onPick: (i) => setState(() {
          _filter = i < 0 ? null : _filters[i].$1;
          _visible = _pageSize;
        }),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final all = _filtered;
    final shown = all?.take(_visible).toList() ?? <CustomerSummary>[];
    final more = all != null && all.length > shown.length;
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
        padding: EdgeInsets.symmetric(vertical: 48),
        child: LoadingView(),
      );
    } else if (all.isEmpty) {
      final searching = _search.text.trim().isNotEmpty;
      state = EmptyCard(
        searching || _filter != null
            ? 'No matching customers. Try another search or filter.'
            : _config.emptyMessage,
        icon: Icons.people_outline,
      );
    } else {
      state = null;
    }

    return RefreshIndicator(
      onRefresh: _reload,
      child: ListView.builder(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        itemCount: 1 + (state != null ? 1 : shown.length + (more ? 1 : 0)),
        itemBuilder: (context, index) {
          if (index == 0) return _header();
          if (state != null) return state;
          if (index <= shown.length) {
            final item = shown[index - 1];
            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _CustomerRecord(
                item: item,
                onTap: () => _open(item),
              ),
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
    );
  }
}

/// One customer: initial, name, e-mail / phone and three small coloured counts.
class _CustomerRecord extends StatelessWidget {
  const _CustomerRecord({required this.item, required this.onTap});

  final CustomerSummary item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final email = item.email.trim();
    final name = item.displayName.trim();
    final initial = name.isEmpty ? '?' : name[0].toUpperCase();
    final color = Accents.forText(email);
    return SimpleCard(
      onTap: onTap,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      child: Row(
        children: [
          CircleAvatar(
            radius: 22,
            backgroundColor: Accents.soft(color),
            foregroundColor: color,
            child: Text(initial,
                style: const TextStyle(
                    fontSize: 18, fontWeight: FontWeight.w700)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(name.isEmpty ? 'Customer' : name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: t.titleSmall),
                if (name != email || item.phone.isNotEmpty)
                  Text(
                      [if (name != email) email, if (item.phone.isNotEmpty) item.phone]
                          .join(' - '),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: t.bodySmall),
                const SizedBox(height: 4),
                Wrap(
                  spacing: 12,
                  runSpacing: 2,
                  children: [
                    _Count(Icons.assignment_outlined, Accents.blue,
                        '${item.careRequests} requests'),
                    _Count(Icons.workspace_premium_outlined, Accents.violet,
                        '${item.subscriptions} plans'),
                    _Count(Icons.payments_outlined, Accents.green,
                        '${item.payments} payments'),
                  ],
                ),
              ],
            ),
          ),
          const Icon(Icons.chevron_right_rounded, color: AppColors.textSubtle),
        ],
      ),
    );
  }
}

class _Count extends StatelessWidget {
  const _Count(this.icon, this.color, this.text);
  final IconData icon;
  final Color color;
  final String text;

  @override
  Widget build(BuildContext context) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 4),
          Text(text, style: Theme.of(context).textTheme.bodySmall),
        ],
      );
}

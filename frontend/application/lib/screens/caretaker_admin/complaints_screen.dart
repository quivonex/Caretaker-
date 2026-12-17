import 'package:flutter/material.dart';

import '../../api/api_exception.dart';
import '../../models/complaints/complaint_model.dart';
import '../../utils/app_colors.dart';
import '../../utils/helpers.dart';
import '../../widgets/common/status_chip.dart';
import '../../widgets/simple/simple_design.dart' show IconTile, SimpleCard;
import '../../widgets/tables/resource_config.dart';
import '../../widgets/tables/resource_detail.dart';
import '../shared/complaint_resources.dart';

/// Caretaker admin: only the complaint list. Counts on top, status pills,
/// search and one simple card per complaint.
class AdminComplaintsScreen extends StatefulWidget {
  const AdminComplaintsScreen({super.key});

  @override
  State<AdminComplaintsScreen> createState() => _AdminComplaintsScreenState();
}

class _AdminComplaintsScreenState extends State<AdminComplaintsScreen> {
  static const _all = 'ALL';
  static const _openStatuses = {'OPEN', 'ASSIGNED', 'IN_PROGRESS'};
  static const _done = {'RESOLVED', 'CLOSED', 'REJECTED'};

  late final ResourceConfig<ComplaintModel> _config = complaintConfig(context);
  final _search = TextEditingController();
  List<ComplaintModel> _items = const [];
  bool _loading = true;
  String? _error;
  String _filter = _all;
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

  Future<void> _reload() async {
    final request = ++_request;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final items = await _config.load();
      if (!mounted || request != _request) return;
      setState(() {
        _items = [...items]..sort((a, b) => b.createdAt.compareTo(a.createdAt));
        _loading = false;
      });
    } catch (e) {
      if (!mounted || request != _request) return;
      setState(() {
        _loading = false;
        _error = e is ApiException ? e.message : 'Unable to load complaints.';
      });
    }
  }

  Future<void> _open(ComplaintModel c) async {
    final changed = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) =>
            ResourceDetailScreen<ComplaintModel>(config: _config, item: c),
      ),
    );
    if (changed == true && mounted) _reload();
  }

  List<ComplaintModel> get _visible {
    final q = _search.text.trim().toLowerCase();
    return _items.where((c) {
      if (_filter == 'OPEN_GROUP' && !_openStatuses.contains(c.status)) {
        return false;
      }
      if (_filter == 'DONE_GROUP' && !_done.contains(c.status)) return false;
      if (q.isEmpty) return true;
      return [
        c.subject,
        c.description,
        c.complaintNumber,
        c.customerEmail,
        c.caretakerEmail ?? '',
      ].any((v) => v.toLowerCase().contains(q));
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final open = _items.where((c) => _openStatuses.contains(c.status)).length;
    final done = _items.where((c) => _done.contains(c.status)).length;
    final urgent = _items
        .where(
          (c) =>
              _openStatuses.contains(c.status) &&
              (c.priority == 'HIGH' || c.priority == 'URGENT'),
        )
        .length;
    final visible = _visible;

    return RefreshIndicator(
      onRefresh: _reload,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
        children: [
          SimpleCard(
            padding: EdgeInsets.zero,
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _Count('Open', open, AppColors.warning),
                  const VerticalDivider(width: 1),
                  _Count('Urgent', urgent, AppColors.danger),
                  const VerticalDivider(width: 1),
                  _Count('Resolved', done, AppColors.success),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _search,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
              hintText: 'Search complaints',
              prefixIcon: Icon(Icons.search_rounded),
              isDense: true,
            ),
          ),
          const SizedBox(height: 12),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _Pill(
                  'All  ${_items.length}',
                  _filter == _all,
                  () => setState(() => _filter = _all),
                ),
                _Pill(
                  'Open  $open',
                  _filter == 'OPEN_GROUP',
                  () => setState(() => _filter = 'OPEN_GROUP'),
                ),
                _Pill(
                  'Resolved  $done',
                  _filter == 'DONE_GROUP',
                  () => setState(() => _filter = 'DONE_GROUP'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          if (_loading)
            const Padding(
              padding: EdgeInsets.only(top: 60),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (_error != null)
            _Empty(
              Icons.wifi_off_rounded,
              'Could not load complaints',
              _error!,
              action: TextButton(
                onPressed: _reload,
                child: const Text('Try again'),
              ),
            )
          else if (visible.isEmpty)
            const _Empty(
              Icons.verified_outlined,
              'No complaints',
              'Complaints from customers and your team show here.',
            )
          else
            for (final c in visible)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: SimpleCard(
                  onTap: () => _open(c),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const IconTile(
                            Icons.report_problem_outlined,
                            size: 40,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  c.subject,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: t.titleSmall,
                                ),
                                Text(
                                  c.complaintNumber,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: t.bodySmall,
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          StatusChip(c.status),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Text(
                        c.description,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: t.bodyMedium,
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 14,
                        runSpacing: 4,
                        children: [
                          _Meta(Icons.person_outline, c.customerEmail),
                          if (c.caretakerEmail != null)
                            _Meta(
                              Icons.medical_services_outlined,
                              c.caretakerEmail!,
                            ),
                          if (c.category != null)
                            _Meta(Icons.label_outline, Fmt.label(c.category)),
                          _Meta(
                            Icons.flag_outlined,
                            '${Fmt.label(c.priority)} priority',
                          ),
                          _Meta(Icons.schedule, Fmt.date(c.createdAt) ?? '-'),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
        ],
      ),
    );
  }
}

class _Count extends StatelessWidget {
  const _Count(this.label, this.value, this.color);

  final String label;
  final int value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 14),
        child: Column(
          children: [
            Text(
              '$value',
              style: t.headlineSmall?.copyWith(
                color: color,
                fontWeight: FontWeight.w700,
              ),
            ),
            Text(label, style: t.bodySmall),
          ],
        ),
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill(this.label, this.selected, this.onTap);

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(right: 8),
    child: Material(
      color: selected ? AppColors.primary : AppColors.surface,
      shape: StadiumBorder(
        side: BorderSide(
          color: selected ? AppColors.primary : AppColors.border,
        ),
      ),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          child: Text(
            label,
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
              color: selected ? Colors.white : AppColors.text,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ),
    ),
  );
}

class _Meta extends StatelessWidget {
  const _Meta(this.icon, this.text);

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(icon, size: 14, color: AppColors.textMuted),
      const SizedBox(width: 4),
      ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 200),
        child: Text(
          text,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ),
    ],
  );
}

class _Empty extends StatelessWidget {
  const _Empty(this.icon, this.title, this.message, {this.action});

  final IconData icon;
  final String title;
  final String message;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(top: 48),
      child: Column(
        children: [
          IconTile(icon, size: 60),
          const SizedBox(height: 12),
          Text(title, style: t.titleMedium),
          const SizedBox(height: 4),
          Text(message, textAlign: TextAlign.center, style: t.bodySmall),
          ?action,
        ],
      ),
    );
  }
}
